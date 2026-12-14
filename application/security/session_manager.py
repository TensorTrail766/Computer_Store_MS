
from __future__ import annotations

from time import time

from flask import session, current_app

from application.contracts import AuthenticatedUser

from application.exceptions import AuthenticationError

from application.services import auth_service



STAFF_ID_KEY = "staff_id"
LAST_ACTIVITY_KEY = "last_activity"



def _current_timestamp() -> int:
    """Return the current Unix timestamp."""

    return int(time())


def _session_timeout() -> int:
    """Return the configured inactivity timeout."""

    return int(
        current_app.permanent_session_lifetime.total_seconds()
    )



def create_session(user: AuthenticatedUser) -> None:
    """Create a session after successful authentication."""

    if not isinstance(user, AuthenticatedUser):
        raise AuthenticationError()

    if type(user.staff_id) is not int or user.staff_id <= 0:
        raise AuthenticationError()

    # Remove previous session data.
    session.clear()

    session.permanent = True

    session[STAFF_ID_KEY] = user.staff_id

    session[LAST_ACTIVITY_KEY] = _current_timestamp()




def get_session_staff_id() -> int | None:
    """Retrieve the staff ID stored in the session."""

    staff_id = session.get(STAFF_ID_KEY)

    if type(staff_id) is not int or staff_id <= 0:
        return None

    return staff_id



def is_session_expired() -> bool:
    """Determine whether the session has expired."""

    if get_session_staff_id() is None:
        return True

    last_activity = session.get(LAST_ACTIVITY_KEY)

    if type(last_activity) is not int:
        return True

    current_time = _current_timestamp()

    if last_activity > current_time:
        return True

    elapsed = current_time - last_activity

    return elapsed >= _session_timeout()



def refresh_session() -> None:
    """Refresh the inactivity timestamp."""

    if is_session_expired():

        destroy_session()

        raise AuthenticationError(
            "Your session has expired. Please log in again."
        )

    session[LAST_ACTIVITY_KEY] = _current_timestamp()




def get_session_user() -> AuthenticatedUser:
    """Validate the session and retrieve current staff identity."""

    staff_id = get_session_staff_id()

    if staff_id is None:

        destroy_session()

        raise AuthenticationError(
            "Please log in to continue."
        )

    if is_session_expired():

        destroy_session()

        raise AuthenticationError(
            "Your session has expired. Please log in again."
        )

    try:

        user = auth_service.get_current_user(
            staff_id
        )

    except AuthenticationError:

        destroy_session()

        raise

    # Refresh only after successful identity validation.
    refresh_session()

    return user


def is_authenticated() -> bool:
    """Check whether the current session is authenticated."""

    try:

        get_session_user()

        return True

    except AuthenticationError:

        return False



def destroy_session() -> None:
    """Remove all session data."""

    session.clear()



def logout_session() -> None:
    """Record logout and clear the current session."""

    staff_id = get_session_staff_id()

    try:

        if staff_id is not None and not is_session_expired():

            auth_service.logout_user(
                staff_id
            )

    finally:

        destroy_session()
