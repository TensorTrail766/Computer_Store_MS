
from unittest.mock import Mock

import pytest

from flask import Flask, g

from application.contracts import AuthenticatedUser

from application.exceptions import (
    AuthenticationError,
    AuthorizationError,
    AccountDeactivatedError
)

from application.security.permissions import (
    Role,
    Action
)

from application.security import (
    decorators as security
)


# ==========================================================
# FIXTURES
# ==========================================================

@pytest.fixture
def request_context():

    app = Flask(__name__)

    app.config.update(
        TESTING=True,
        SECRET_KEY="isolated-unit-test-secret"
    )

    with app.test_request_context("/"):
        yield


@pytest.fixture
def dependencies(monkeypatch, request_context):

    user = AuthenticatedUser(
        staff_id=1,
        full_name="Test Administrator",
        username="test_admin",
        role="ADMIN"
    )

    session_user = Mock(return_value=user)

    monkeypatch.setattr(
        security,
        "get_session_user",
        session_user
    )

    return session_user


# ==========================================================
# AUTHENTICATION TESTS
# ==========================================================

def test_login_required(dependencies):

    @security.login_required
    def protected_view():
        return "Access granted"

    assert protected_view() == "Access granted"

    assert g.current_user.staff_id == 1

    dependencies.assert_called_once()


def test_unauthenticated_request(dependencies):

    dependencies.side_effect = AuthenticationError()

    view = Mock()

    protected_view = security.login_required(view)

    with pytest.raises(AuthenticationError):
        protected_view()

    view.assert_not_called()


def test_deactivated_account(dependencies):

    dependencies.side_effect = (
        AccountDeactivatedError()
    )

    @security.login_required
    def protected_view():
        return "Access granted"

    with pytest.raises(AccountDeactivatedError):
        protected_view()


# ==========================================================
# PERMISSION TESTS
# ==========================================================

def test_admin_permission(dependencies):

    @security.permission_required(Action.MANAGE_STAFF)
    def protected_view():
        return "Staff management"

    assert protected_view() == "Staff management"

    assert g.current_user.role == "ADMIN"


def test_sales_permission_denied(dependencies):

    dependencies.return_value = AuthenticatedUser(
        staff_id=2,
        full_name="Sales Employee",
        username="test_sales",
        role="SALES"
    )

    @security.permission_required(Action.MANAGE_STAFF)
    def protected_view():
        return "Staff management"

    with pytest.raises(AuthorizationError):
        protected_view()


def test_manager_permission_denied(dependencies):

    dependencies.return_value = AuthenticatedUser(
        staff_id=3,
        full_name="Test Manager",
        username="test_manager",
        role="MANAGER"
    )

    @security.permission_required(Action.MANAGE_STAFF)
    def protected_view():
        return "Staff management"

    with pytest.raises(AuthorizationError):
        protected_view()


def test_permission_requires_login(dependencies):

    dependencies.side_effect = AuthenticationError()

    @security.permission_required(Action.MANAGE_STAFF)
    def protected_view():
        return "Staff management"

    with pytest.raises(AuthenticationError):
        protected_view()


# ==========================================================
# ROLE TESTS
# ==========================================================

def test_admin_role(dependencies):

    @security.role_required(Role.ADMIN)
    def protected_view():
        return "Administrator"

    assert protected_view() == "Administrator"


def test_multiple_roles(dependencies):

    dependencies.return_value = AuthenticatedUser(
        staff_id=3,
        full_name="Test Manager",
        username="test_manager",
        role="MANAGER"
    )

    @security.role_required(
        Role.ADMIN,
        Role.MANAGER
    )
    def protected_view():
        return "Management"

    assert protected_view() == "Management"


def test_role_denied(dependencies):

    dependencies.return_value = AuthenticatedUser(
        staff_id=2,
        full_name="Sales Employee",
        username="test_sales",
        role="SALES"
    )

    @security.role_required(Role.ADMIN)
    def protected_view():
        return "Administrator"

    with pytest.raises(AuthorizationError):
        protected_view()


def test_empty_roles():

    with pytest.raises(ValueError):
        security.role_required()


def test_role_requires_login(dependencies):

    dependencies.side_effect = AuthenticationError()

    @security.role_required(Role.ADMIN)
    def protected_view():
        return "Administrator"

    with pytest.raises(AuthenticationError):
        protected_view()


# ==========================================================
# DECORATOR BEHAVIOR
# ==========================================================

def test_preserve_function_name(dependencies):

    @security.login_required
    def original_function():
        return True

    assert original_function.__name__ == (
        "original_function"
    )


def test_preserve_arguments(dependencies):

    @security.login_required
    def protected_view(staff_id, status):

        return staff_id, status

    result = protected_view(
        10,
        status=True
    )

    assert result == (10, True)


def test_current_user_available(dependencies):

    @security.login_required
    def protected_view():

        return g.current_user.staff_id

    assert protected_view() == 1
