
from __future__ import annotations

from datetime import (
    datetime,
    timedelta,
    timezone
)

from flask import current_app
from oracledb import Connection

from application.exceptions import (
    AccountLockedError
)

from application.repositories.queries import (
    audit_repository
)




def _max_attempts() -> int:
    """Return the configured maximum login attempts."""

    return current_app.config["LOGIN_MAX_ATTEMPTS"]


def _attempt_window() -> int:
    """Return the failed-attempt window in seconds."""

    return current_app.config["LOGIN_ATTEMPT_WINDOW"]


def _lock_duration() -> int:
    """Return the account lock duration in seconds."""

    return current_app.config["LOGIN_LOCK_DURATION"]


def _as_utc(value: datetime) -> datetime:
    """Normalize an Oracle UTC timestamp."""

    if value.tzinfo is None:
        return value.replace(tzinfo=timezone.utc)

    return value.astimezone(timezone.utc)


def get_failed_attempts(
    connection: Connection,
    staff_id: int
) -> int:
    """Retrieve the current failed-attempt count."""

    return audit_repository.count_failed_logins(
        connection,
        staff_id,
        _attempt_window()
    )




def get_lock_expiration(
    connection: Connection,
    staff_id: int
) -> datetime | None:
    """Return the current lock expiration, if applicable."""

    locked_at = (
        audit_repository.get_latest_security_event(
            connection,
            staff_id,
            "ACCOUNT_LOCKED"
        )
    )

    if locked_at is None:
        return None

    locked_at = _as_utc(locked_at)

    unlocked_at = (
        audit_repository.get_latest_security_event(
            connection,
            staff_id,
            "ACCOUNT_UNLOCKED"
        )
    )

    if unlocked_at is not None:

        unlocked_at = _as_utc(unlocked_at)

        if unlocked_at >= locked_at:
            return None

    expiration = locked_at + timedelta(
        seconds=_lock_duration()
    )

    if expiration <= datetime.now(timezone.utc):
        return None

    return expiration


def is_account_locked(
    connection: Connection,
    staff_id: int
) -> bool:
    """Determine whether an account is temporarily locked."""

    return get_lock_expiration(
        connection,
        staff_id
    ) is not None


def get_remaining_lock_seconds(
    connection: Connection,
    staff_id: int
) -> int:
    """Return the remaining lock duration in seconds."""

    expiration = get_lock_expiration(
        connection,
        staff_id
    )

    if expiration is None:
        return 0

    remaining = (
        expiration - datetime.now(timezone.utc)
    ).total_seconds()

    return max(0, int(remaining))


def ensure_account_unlocked(
    connection: Connection,
    staff_id: int
) -> None:
    """Reject authentication when an account is locked."""

    if is_account_locked(connection, staff_id):
        raise AccountLockedError()




def register_failed_attempt(
    connection: Connection,
    staff_id: int | None
) -> bool:
    """
    Record an unsuccessful authentication attempt.

    Returns True if the account is currently locked
    or becomes locked after this attempt.

    The caller must own the transaction and lock the
    STAFF row for a known staff member.
    """

    if staff_id is None:

        audit_repository.record_login_failure(
            connection,
            None
        )

        return False

    if is_account_locked(connection, staff_id):

        audit_repository.record_login_blocked(
            connection,
            staff_id
        )

        return True

    audit_repository.record_login_failure(
        connection,
        staff_id
    )

    failed_attempts = get_failed_attempts(
        connection,
        staff_id
    )

    if failed_attempts >= _max_attempts():

        audit_repository.record_account_locked(
            connection,
            staff_id
        )

        return True

    return False



def register_successful_login(
    connection: Connection,
    staff_id: int
) -> None:
    """Record authentication success and reset failures."""

    ensure_account_unlocked(
        connection,
        staff_id
    )

    audit_repository.record_login_success(
        connection,
        staff_id
    )



def unlock_account(
    connection: Connection,
    actor_id: int,
    staff_id: int
) -> bool:
    """
    Clear an account's temporary login lock.

    The caller must verify administrator authorization
    and acquire the target STAFF row lock.
    """

    if not is_account_locked(
        connection,
        staff_id
    ):
        return False

    audit_repository.record_account_unlocked(
        connection,
        actor_id,
        staff_id
    )

    return True
