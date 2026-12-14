
from contextlib import contextmanager
from datetime import date
from decimal import Decimal
from unittest.mock import Mock

import pytest

from application.exceptions import (
    ValidationError,
    ConflictError,
    AuthorizationError,
    NotFoundError
)

from application.services import (
    staff_service as service
)

from application.security.permissions import Action

from application.security.password import (
    verify_password
)


@pytest.fixture
def dependencies(monkeypatch):

    connection = Mock()
    repo = Mock()
    protection = Mock()
    authorize = Mock()

    repo.find_by_id_for_update.return_value = {
        "staff_id": 2,
        "role": "SALES",
        "username": "test_user",
        "is_active": True
    }

    repo.username_exists.return_value = False
    repo.create_staff.return_value = 2

    repo.update_staff.return_value = 1
    repo.update_status.return_value = 1
    repo.update_role.return_value = 1
    repo.update_credentials.return_value = 1
    repo.update_password.return_value = 1
    repo.link_employee_party.return_value = 1

    protection.unlock_account.return_value = True

    @contextmanager
    def fake_transaction():
        yield connection

    monkeypatch.setattr(
        service, "transaction", fake_transaction
    )

    monkeypatch.setattr(
        service, "staff_repository", repo
    )

    monkeypatch.setattr(
        service, "login_protection", protection
    )

    monkeypatch.setattr(
        service, "authorize_actor", authorize
    )

    return connection, repo, protection, authorize


def test_create_staff(dependencies):

    conn, repo, protection, authorize = dependencies

    sid = service.create_staff(
        1,
        full_name="Test Employee",
        hire_date=date(2025, 1, 1),
        role="SALES",
        salary=Decimal("10000.00")
    )

    assert sid == 2

    authorize.assert_called_once_with(
        conn, 1, Action.MANAGE_STAFF
    )

    params = repo.create_staff.call_args.kwargs

    assert params["full_name"] == "Test Employee"
    assert params["password_hash"] is None


def test_create_staff_with_credentials(dependencies):

    conn, repo, protection, authorize = dependencies

    password = "FCSMS-Test-Password-2026"

    service.create_staff(
        1,
        full_name="Test Employee",
        hire_date=date(2025, 1, 1),
        role="SALES",
        username="test_user",
        password=password
    )

    params = repo.create_staff.call_args.kwargs

    assert params["password_hash"] != password

    assert verify_password(
        params["password_hash"],
        password
    )


def test_duplicate_username(dependencies):

    conn, repo, protection, authorize = dependencies

    repo.username_exists.return_value = True

    with pytest.raises(ConflictError):

        service.create_staff(
            1,
            full_name="Duplicate",
            hire_date=date(2025, 1, 1),
            role="SALES",
            username="test_user",
            password="FCSMS-Test-Password-2026"
        )

    repo.create_staff.assert_not_called()


def test_invalid_salary(dependencies):

    with pytest.raises(ValidationError):

        service.create_staff(
            1,
            full_name="Test Employee",
            hire_date=date(2025, 1, 1),
            role="SALES",
            salary=Decimal("-100.00")
        )


def test_invalid_salary_precision(dependencies):

    with pytest.raises(ValidationError):

        service.create_staff(
            1,
            full_name="Test Employee",
            hire_date=date(2025, 1, 1),
            role="SALES",
            salary=Decimal("100.123")
        )


def test_invalid_role(dependencies):

    with pytest.raises(ValidationError):

        service.change_staff_role(
            1, 2, "INVALID_ROLE"
        )


def test_missing_credentials(dependencies):

    with pytest.raises(ValidationError):

        service.create_staff(
            1,
            full_name="Test Employee",
            hire_date=date(2025, 1, 1),
            role="SALES",
            username="test_user"
        )


def test_deactivate_staff(dependencies):

    conn, repo, protection, authorize = dependencies

    service.change_staff_status(
        1, 2, False
    )

    repo.update_status.assert_called_once_with(
        conn, 2, False
    )


def test_self_deactivation(dependencies):

    conn, repo, protection, authorize = dependencies

    with pytest.raises(ConflictError):

        service.change_staff_status(
            1, 1, False
        )

    repo.update_status.assert_not_called()


def test_self_demotion(dependencies):

    conn, repo, protection, authorize = dependencies

    with pytest.raises(ConflictError):

        service.change_staff_role(
            1, 1, "SALES"
        )

    repo.update_role.assert_not_called()


def test_unauthorized_staff_management(dependencies):

    conn, repo, protection, authorize = dependencies

    authorize.side_effect = AuthorizationError()

    with pytest.raises(AuthorizationError):

        service.change_staff_status(
            3, 2, False
        )

    repo.update_status.assert_not_called()


def test_nonexistent_staff(dependencies):

    conn, repo, protection, authorize = dependencies

    repo.find_by_id.return_value = None

    with pytest.raises(NotFoundError):

        service.get_staff(1, 999)


def test_reset_password(dependencies):

    conn, repo, protection, authorize = dependencies

    password = "FCSMS-New-Password-2026"

    service.reset_staff_password(
        1, 2, password
    )

    args = repo.update_password.call_args.args

    assert args[1] == 2
    assert verify_password(args[2], password)

    protection.unlock_account.assert_called_once_with(
        conn, 1, 2
    )


def test_reset_admin_password_rejected(dependencies):

    conn, repo, protection, authorize = dependencies

    repo.find_by_id_for_update.return_value = {
        "staff_id": 2,
        "role": "ADMIN",
        "username": "admin"
    }

    with pytest.raises(AuthorizationError):

        service.reset_staff_password(
            1,
            2,
            "FCSMS-New-Password-2026"
        )

    repo.update_password.assert_not_called()


def test_unlock_account(dependencies):

    conn, repo, protection, authorize = dependencies

    result = service.unlock_staff_account(
        1, 2
    )

    assert result is True

    protection.unlock_account.assert_called_once_with(
        conn, 1, 2
    )


def test_employee_party_linkage(dependencies):

    conn, repo, protection, authorize = dependencies

    service.link_employee_party(
        1, 2, 10
    )

    authorize.assert_called_once_with(
        conn, 1, Action.LINK_EMPLOYEE_PARTY
    )

    repo.link_employee_party.assert_called_once_with(
        conn, 2, 10
    )
