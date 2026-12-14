
from contextlib import contextmanager
from unittest.mock import Mock

import pytest

from application.contracts import (
    StaffCredentials,
    StaffIdentity,
    AuthenticatedUser
)

from application.exceptions import (
    AuthenticationError,
    AccountDeactivatedError,
    AccountLockedError,
    AuthorizationError
)

from application.security.password import hash_password

from application.security.permissions import Action

from application.services import auth_service as auth


TEST_PASSWORD = "FCSMS-Test-Password-2026"

TEST_HASH = hash_password(TEST_PASSWORD)


@pytest.fixture
def dependencies(monkeypatch):

    connection = Mock()

    state = {
        "committed": False
    }

    @contextmanager
    def fake_transaction():

        yield connection

        state["committed"] = True

    monkeypatch.setattr(
        auth,
        "transaction",
        fake_transaction
    )

    staff = Mock()
    audit = Mock()
    protection = Mock()

    staff.find_credentials.return_value = StaffCredentials(
        staff_id=1,
        full_name="Test Employee",
        username="test_user",
        password_hash=TEST_HASH,
        role="SALES",
        is_active=True
    )

    staff.find_by_id_for_update.return_value = {
        "staff_id": 1
    }

    staff.find_identity.return_value = StaffIdentity(
        staff_id=1,
        full_name="Test Employee",
        username="test_user",
        role="SALES",
        is_active=True,
        login_enabled=True
    )

    protection.is_account_locked.return_value = False

    protection.register_failed_attempt.return_value = False

    monkeypatch.setattr(
        auth,
        "staff_repository",
        staff
    )

    monkeypatch.setattr(
        auth,
        "audit_repository",
        audit
    )

    monkeypatch.setattr(
        auth,
        "login_protection",
        protection
    )

    return connection, staff, audit, protection, state


def test_successful_login(dependencies):

    conn, staff, audit, protection, state = dependencies

    user = auth.authenticate_user(
        "test_user",
        TEST_PASSWORD
    )

    assert isinstance(user, AuthenticatedUser)

    assert user.staff_id == 1
    assert user.username == "test_user"
    assert user.role == "SALES"

    assert not hasattr(user, "password_hash")

    staff.find_by_id_for_update.assert_called_once_with(
        conn, 1
    )

    protection.register_successful_login.assert_called_once_with(
        conn, 1
    )

    assert state["committed"] is True


def test_invalid_password(dependencies):

    conn, staff, audit, protection, state = dependencies

    with pytest.raises(AuthenticationError):

        auth.authenticate_user(
            "test_user",
            "incorrect-password"
        )

    protection.register_failed_attempt.assert_called_once_with(
        conn, 1
    )

    assert state["committed"] is True


def test_unknown_username(dependencies):

    conn, staff, audit, protection, state = dependencies

    staff.find_credentials.return_value = None

    with pytest.raises(AuthenticationError):

        auth.authenticate_user(
            "unknown_user",
            TEST_PASSWORD
        )

    protection.register_failed_attempt.assert_called_once_with(
        conn, None
    )

    assert state["committed"] is True


def test_deactivated_account(dependencies):

    conn, staff, audit, protection, state = dependencies

    staff.find_credentials.return_value = StaffCredentials(
        staff_id=1,
        full_name="Test Employee",
        username="test_user",
        password_hash=TEST_HASH,
        role="SALES",
        is_active=False
    )

    with pytest.raises(AccountDeactivatedError):

        auth.authenticate_user(
            "test_user",
            TEST_PASSWORD
        )

    audit.record_login_blocked.assert_called_once_with(
        conn, 1
    )

    assert state["committed"] is True


def test_locked_account(dependencies):

    conn, staff, audit, protection, state = dependencies

    protection.is_account_locked.return_value = True

    with pytest.raises(AccountLockedError):

        auth.authenticate_user(
            "test_user",
            TEST_PASSWORD
        )

    audit.record_login_blocked.assert_called_once_with(
        conn, 1
    )

    assert state["committed"] is True


def test_attempt_limit_reached(dependencies):

    conn, staff, audit, protection, state = dependencies

    protection.register_failed_attempt.return_value = True

    with pytest.raises(AccountLockedError):

        auth.authenticate_user(
            "test_user",
            "incorrect-password"
        )

    assert state["committed"] is True


def test_invalid_input(dependencies):

    with pytest.raises(AuthenticationError):

        auth.authenticate_user("", TEST_PASSWORD)

    with pytest.raises(AuthenticationError):

        auth.authenticate_user("test_user", "")


def test_current_user(dependencies):

    user = auth.get_current_user(1)

    assert user.staff_id == 1
    assert user.role == "SALES"


def test_credentials_removed(dependencies):

    conn, staff, audit, protection, state = dependencies

    staff.find_identity.return_value = StaffIdentity(
        staff_id=1,
        full_name="Test Employee",
        username=None,
        role="SALES",
        is_active=True,
        login_enabled=False
    )

    with pytest.raises(AuthenticationError):

        auth.get_current_user(1)


def test_authorized_action(dependencies):

    user = auth.authorize_user(
        1,
        Action.MANAGE_SALES
    )

    assert user.role == "SALES"


def test_unauthorized_action(dependencies):

    with pytest.raises(AuthorizationError):

        auth.authorize_user(
            1,
            Action.MANAGE_STAFF
        )


def test_logout(dependencies):

    conn, staff, audit, protection, state = dependencies

    auth.logout_user(1)

    audit.record_logout.assert_called_once_with(
        conn, 1
    )

    assert state["committed"] is True
