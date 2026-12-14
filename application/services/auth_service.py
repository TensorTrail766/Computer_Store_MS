
from __future__ import annotations

from secrets import token_hex

from oracledb import Connection

from application.contracts import AuthenticatedUser

from application.exceptions import (
    AuthenticationError,
    AccountDeactivatedError,
    AccountLockedError
)

from application.repositories import transaction

from application.repositories.queries import (
    staff_repository,
    audit_repository
)

from application.security import login_protection

from application.security.password import (
    hash_password,
    verify_password
)

from application.security.permissions import (
    Role,
    Action,
    require_permission
)




MAX_USERNAME_LENGTH = 80
MAX_PASSWORD_LENGTH = 256

# Used to perform password verification even when
# the submitted username does not exist.
_DUMMY_PASSWORD_HASH = hash_password(token_hex(32))



def _validate_credentials(
    username: str,
    password: str
) -> str:
    """Validate authentication input."""

    if not isinstance(username, str):
        raise AuthenticationError()

    username = username.strip()

    if not username or len(username) > MAX_USERNAME_LENGTH:
        raise AuthenticationError()

    if not isinstance(password, str):
        raise AuthenticationError()

    if not password or len(password) > MAX_PASSWORD_LENGTH:
        raise AuthenticationError()

    return username


def _build_authenticated_user(identity) -> AuthenticatedUser:
    """Construct a safe authenticated-user DTO."""

    try:
        role = Role(identity.role)
    except (ValueError, TypeError):
        raise AuthenticationError() from None

    if not identity.username:
        raise AuthenticationError()

    return AuthenticatedUser(
        staff_id=identity.staff_id,
        full_name=identity.full_name,
        username=identity.username,
        role=role.value
    )




def authenticate_user(
    username: str,
    password: str
) -> AuthenticatedUser:
    """Authenticate a user and persist authentication events."""

    username = _validate_credentials(
        username,
        password
    )

    user = None
    failure = None

    with transaction() as connection:

        credentials = staff_repository.find_credentials(
            connection,
            username
        )

        # Serialize authentication operations for a
        # known account using its STAFF row lock.
        if credentials is not None:

            original_staff_id = credentials.staff_id

            locked_row = staff_repository.find_by_id_for_update(
                connection,
                original_staff_id
            )

            if locked_row is None:
                credentials = None

            else:

                credentials = staff_repository.find_credentials(
                    connection,
                    username
                )

                # Credentials may have changed while
                # waiting to acquire the row lock.
                if (
                    credentials is not None
                    and credentials.staff_id != original_staff_id
                ):
                    credentials = None

        # Unknown username.
        if credentials is None:

            verify_password(
                _DUMMY_PASSWORD_HASH,
                password
            )

            login_protection.register_failed_attempt(
                connection,
                None
            )

            failure = AuthenticationError()

        # Temporarily locked account.
        elif login_protection.is_account_locked(
            connection,
            credentials.staff_id
        ):

            audit_repository.record_login_blocked(
                connection,
                credentials.staff_id
            )

            failure = AccountLockedError()

        else:

            password_hash = (
                credentials.password_hash
                or _DUMMY_PASSWORD_HASH
            )

            password_valid = verify_password(
                password_hash,
                password
            )

            if (
                not credentials.password_hash
                or not password_valid
            ):

                locked = login_protection.register_failed_attempt(
                    connection,
                    credentials.staff_id
                )

                failure = (
                    AccountLockedError()
                    if locked
                    else AuthenticationError()
                )

            elif not credentials.is_active:

                audit_repository.record_login_blocked(
                    connection,
                    credentials.staff_id
                )

                failure = AccountDeactivatedError()

            else:

                user = _build_authenticated_user(
                    credentials
                )

                login_protection.register_successful_login(
                    connection,
                    credentials.staff_id
                )

    # The transaction must commit before raising an
    # authentication failure, preserving audit events.
    if failure is not None:
        raise failure

    if user is None:
        raise AuthenticationError()

    return user




def _get_current_user(
    connection: Connection,
    staff_id: int
) -> AuthenticatedUser:
    """Validate an existing identity using a connection."""

    if type(staff_id) is not int or staff_id <= 0:
        raise AuthenticationError()

    identity = staff_repository.find_identity(
        connection,
        staff_id
    )

    if identity is None:
        raise AuthenticationError()

    if not identity.is_active:
        raise AccountDeactivatedError()

    if not identity.login_enabled:
        raise AuthenticationError()

    return _build_authenticated_user(identity)


def get_current_user(
    staff_id: int
) -> AuthenticatedUser:
    """Retrieve and validate the current staff identity."""

    with transaction() as connection:

        return _get_current_user(
            connection,
            staff_id
        )




def authorize_actor(
    connection: Connection,
    staff_id: int,
    action: Action
) -> AuthenticatedUser:
    """Authorize an actor within an existing transaction."""

    user = _get_current_user(
        connection,
        staff_id
    )

    require_permission(
        user.role,
        action
    )

    return user


def authorize_user(
    staff_id: int,
    action: Action
) -> AuthenticatedUser:
    """Perform a standalone authorization check."""

    with transaction() as connection:

        return authorize_actor(
            connection,
            staff_id,
            action
        )


# ==========================================================
# LOGOUT
# ==========================================================

def logout_user(staff_id: int) -> None:
    """Record logout for a previously authenticated user."""

    if type(staff_id) is not int or staff_id <= 0:
        raise AuthenticationError()

    with transaction() as connection:

        identity = staff_repository.find_identity(
            connection,
            staff_id
        )

        if identity is not None:

            audit_repository.record_logout(
                connection,
                staff_id
            )
