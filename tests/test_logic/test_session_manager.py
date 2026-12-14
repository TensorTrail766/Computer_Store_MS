
from datetime import timedelta
from unittest.mock import Mock

import pytest

from flask import Flask, session

from application.contracts import AuthenticatedUser

from application.exceptions import (
    AuthenticationError,
    AccountDeactivatedError,
    DatabaseError
)

from application.security import (
    session_manager as manager
)




@pytest.fixture
def user():

    return AuthenticatedUser(
        staff_id=1,
        full_name="Test Employee",
        username="test_user",
        role="SALES"
    )


@pytest.fixture
def request_context():

    app = Flask(__name__)

    app.config.update(
        TESTING=True,
        SECRET_KEY="isolated-unit-test-secret",
        PERMANENT_SESSION_LIFETIME=timedelta(minutes=30),
        SESSION_COOKIE_HTTPONLY=True,
        SESSION_COOKIE_SAMESITE="Lax"
    )

    with app.test_request_context("/"):
        yield


@pytest.fixture
def dependencies(
    monkeypatch,
    request_context,
    user
):

    service = Mock()

    service.get_current_user.return_value = user

    clock = {
        "timestamp": 10000
    }

    monkeypatch.setattr(
        manager,
        "auth_service",
        service
    )

    monkeypatch.setattr(
        manager,
        "_current_timestamp",
        lambda: clock["timestamp"]
    )

    return service, clock


# ==========================================================
# SESSION CREATION
# ==========================================================

def test_create_session(dependencies, user):

    manager.create_session(user)

    assert session["staff_id"] == 1

    assert session["last_activity"] == 10000

    assert session.permanent is True

    assert "password" not in session

    assert "password_hash" not in session

    assert "role" not in session


def test_previous_session_cleared(dependencies, user):

    session["old_data"] = "previous session"

    manager.create_session(user)

    assert "old_data" not in session


def test_invalid_session_user(dependencies):

    with pytest.raises(AuthenticationError):

        manager.create_session(None)



def test_get_staff_id(dependencies, user):

    manager.create_session(user)

    assert manager.get_session_staff_id() == 1


def test_missing_session(dependencies):

    assert manager.get_session_staff_id() is None

    with pytest.raises(AuthenticationError):

        manager.get_session_user()


def test_invalid_staff_id(dependencies):

    session["staff_id"] = True

    assert manager.get_session_staff_id() is None


def test_active_session(dependencies, user):

    service, clock = dependencies

    manager.create_session(user)

    clock["timestamp"] += 1799

    assert not manager.is_session_expired()


def test_expired_session(dependencies, user):

    service, clock = dependencies

    manager.create_session(user)

    clock["timestamp"] += 1800

    assert manager.is_session_expired()

    with pytest.raises(AuthenticationError):

        manager.get_session_user()

    assert "staff_id" not in session


def test_missing_activity_timestamp(
    dependencies,
    user
):

    manager.create_session(user)

    session.pop("last_activity")

    assert manager.is_session_expired()


def test_future_activity_timestamp(
    dependencies,
    user
):

    manager.create_session(user)

    session["last_activity"] = 20000

    assert manager.is_session_expired()




def test_refresh_session(dependencies, user):

    service, clock = dependencies

    manager.create_session(user)

    clock["timestamp"] += 300

    manager.refresh_session()

    assert session["last_activity"] == 10300




def test_authenticated_session(
    dependencies,
    user
):

    service, clock = dependencies

    manager.create_session(user)

    result = manager.get_session_user()

    assert result.staff_id == 1

    service.get_current_user.assert_called_once_with(
        1
    )


def test_authentication_status(
    dependencies,
    user
):

    assert manager.is_authenticated() is False

    manager.create_session(user)

    assert manager.is_authenticated() is True


def test_deactivated_account(
    dependencies,
    user
):

    service, clock = dependencies

    manager.create_session(user)

    service.get_current_user.side_effect = (
        AccountDeactivatedError()
    )

    with pytest.raises(AccountDeactivatedError):

        manager.get_session_user()

    assert "staff_id" not in session


def test_removed_credentials(
    dependencies,
    user
):

    service, clock = dependencies

    manager.create_session(user)

    service.get_current_user.side_effect = (
        AuthenticationError()
    )

    assert manager.is_authenticated() is False

    assert "staff_id" not in session


def test_database_failure(
    dependencies,
    user
):

    service, clock = dependencies

    manager.create_session(user)

    clock["timestamp"] += 300

    service.get_current_user.side_effect = (
        DatabaseError()
    )

    with pytest.raises(DatabaseError):

        manager.get_session_user()

    # Failed validation must not refresh activity.
    assert session["last_activity"] == 10000


def test_destroy_session(dependencies, user):

    manager.create_session(user)

    manager.destroy_session()

    assert not session


def test_logout_session(dependencies, user):

    service, clock = dependencies

    manager.create_session(user)

    manager.logout_session()

    service.logout_user.assert_called_once_with(1)

    assert not session


def test_logout_database_failure(
    dependencies,
    user
):

    service, clock = dependencies

    manager.create_session(user)

    service.logout_user.side_effect = (
        DatabaseError()
    )

    with pytest.raises(DatabaseError):

        manager.logout_session()

    assert not session


def test_logout_without_session(dependencies):

    service, clock = dependencies

    manager.logout_session()

    service.logout_user.assert_not_called()

    assert not session
