
from pathlib import Path

import pytest

from flask import Flask, abort

from flask_wtf.csrf import CSRFError

from application.exceptions import (
    ApplicationError,
    AuthenticationError,
    AccountDeactivatedError,
    AuthorizationError,
    NotFoundError,
    ConflictError,
    ValidationError,
    RateLimitError,
    AccountLockedError,
    DatabaseError
)

from application.handlers.error_handler import (
    register_error_handlers
)


# ==========================================================
# TEST FIXTURE
# ==========================================================

@pytest.fixture
def app():

    root = Path(__file__).resolve().parents[2]

    app = Flask(
        __name__,
        template_folder=str(
            root / "presentation" / "templates"
        ),
        static_folder=str(
            root / "presentation" / "static"
        )
    )

    app.config.update(
        TESTING=True,
        SECRET_KEY="isolated-unit-test-secret"
    )

    register_error_handlers(app)

    errors = {
        "application": ApplicationError(),
        "authentication": AuthenticationError(),
        "deactivated": AccountDeactivatedError(),
        "authorization": AuthorizationError(),
        "not-found": NotFoundError(),
        "conflict": ConflictError(),
        "validation": ValidationError(),
        "rate-limit": RateLimitError(),
        "locked": AccountLockedError(),
        "database": DatabaseError(
            "PRIVATE DATABASE DETAILS"
        ),
        "csrf": CSRFError(
            "PRIVATE CSRF DETAILS"
        ),
        "unexpected": RuntimeError(
            "PRIVATE INTERNAL DETAILS"
        )
    }

    @app.get("/test/<error_name>")
    def raise_error(error_name):

        raise errors[error_name]

    @app.get("/test-http-403")
    def forbidden():

        abort(403)

    return app


@pytest.fixture
def client(app):

    return app.test_client()


# ==========================================================
# APPLICATION EXCEPTION TESTS
# ==========================================================

@pytest.mark.parametrize(
    "error_name, expected_status",
    [
        ("application", 400),
        ("authentication", 401),
        ("deactivated", 401),
        ("authorization", 403),
        ("not-found", 404),
        ("conflict", 409),
        ("validation", 422),
        ("rate-limit", 429),
        ("locked", 429),
        ("database", 500),
        ("csrf", 400),
        ("unexpected", 500)
    ]
)
def test_error_status(
    client,
    error_name,
    expected_status
):

    response = client.get(
        f"/test/{error_name}"
    )

    assert response.status_code == expected_status

    assert b"text/html" in (
        response.content_type.encode()
    )


# ==========================================================
# HTTP ERROR TESTS
# ==========================================================

def test_http_not_found(client):

    response = client.get(
        "/nonexistent-url"
    )

    assert response.status_code == 404


def test_http_forbidden(client):

    response = client.get(
        "/test-http-403"
    )

    assert response.status_code == 403


def test_method_not_allowed(client):

    response = client.post(
        "/test/validation"
    )

    assert response.status_code == 405

    assert "GET" in response.headers["Allow"]


# ==========================================================
# SECURITY TESTS
# ==========================================================

def test_database_details_hidden(client):

    response = client.get(
        "/test/database"
    )

    assert response.status_code == 500

    assert b"PRIVATE DATABASE DETAILS" not in (
        response.data
    )


def test_unexpected_details_hidden(client):

    response = client.get(
        "/test/unexpected"
    )

    assert response.status_code == 500

    assert b"PRIVATE INTERNAL DETAILS" not in (
        response.data
    )


def test_csrf_details_hidden(client):

    response = client.get(
        "/test/csrf"
    )

    assert response.status_code == 400

    assert b"PRIVATE CSRF DETAILS" not in (
        response.data
    )


def test_deactivated_message(client):

    response = client.get(
        "/test/deactivated"
    )

    assert (
        b"Your account has been deactivated."
        in response.data
    )


# ==========================================================
# AUTHENTICATION REDIRECT TEST
# ==========================================================

def test_authentication_redirect(app, client):

    app.add_url_rule(
        "/login",
        endpoint="auth.login",
        view_func=lambda: "Login"
    )

    response = client.get(
        "/test/authentication"
    )

    assert response.status_code == 302

    assert response.headers["Location"].endswith(
        "/login"
    )
    