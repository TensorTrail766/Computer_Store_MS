
from __future__ import annotations

from flask import (
    Flask,
    current_app,
    render_template,
    redirect,
    url_for,
    request,
    flash
)

from flask_wtf.csrf import CSRFError

from werkzeug.exceptions import HTTPException

from application.exceptions import (
    ApplicationError,
    AuthenticationError,
    DatabaseError
)


# ==========================================================
# ERROR TITLES
# ==========================================================

ERROR_TITLES = {
    400: "Bad Request",
    401: "Authentication Required",
    403: "Access Denied",
    404: "Not Found",
    405: "Method Not Allowed",
    409: "Conflict",
    413: "Request Too Large",
    422: "Validation Error",
    429: "Too Many Attempts",
    500: "Internal Server Error",
    503: "Service Unavailable"
}


# ==========================================================
# INTERNAL RESPONSE HELPER
# ==========================================================

def _render_error(
    status_code: int,
    message: str,
    error_code: str
):
    """Render a safe HTML error response."""

    title = ERROR_TITLES.get(
        status_code,
        "Request Error"
    )

    return render_template(
        "errors/error.html",
        status_code=status_code,
        title=title,
        message=message,
        error_code=error_code
    ), status_code


# ==========================================================
# AUTHENTICATION ERRORS
# ==========================================================

def handle_authentication_error(
    error: AuthenticationError
):
    """Handle authentication failures."""

    login_endpoint = "auth.login"

    if (
        request.method in ("GET", "HEAD")
        and login_endpoint in current_app.view_functions
        and request.endpoint != login_endpoint
    ):

        flash(error.message, "warning")

        return redirect(
            url_for(login_endpoint)
        )

    return _render_error(
        error.status_code,
        error.message,
        error.code
    )


# ==========================================================
# APPLICATION ERRORS
# ==========================================================

def handle_application_error(
    error: ApplicationError
):
    """Handle expected application exceptions."""

    return _render_error(
        error.status_code,
        error.message,
        error.code
    )


# ==========================================================
# DATABASE ERRORS
# ==========================================================

def handle_database_error(
    error: DatabaseError
):
    """Log database failures and return a safe response."""

    current_app.logger.error(
        "Database operation failed. Endpoint: %s",
        request.endpoint
    )

    return _render_error(
        500,
        DatabaseError.default_message,
        DatabaseError.code
    )


# ==========================================================
# CSRF ERRORS
# ==========================================================

def handle_csrf_error(error: CSRFError):
    """Handle invalid or expired CSRF tokens."""

    return _render_error(
        400,
        "Your form has expired or is invalid. "
        "Please reload the page and try again.",
        "CSRF_ERROR"
    )


# ==========================================================
# HTTP ERRORS
# ==========================================================

def handle_http_error(error: HTTPException):
    """Handle standard Werkzeug HTTP exceptions."""

    status_code = error.code or 500

    response = error.get_response()

    response.set_data(
        render_template(
            "errors/error.html",
            status_code=status_code,
            title=ERROR_TITLES.get(
                status_code,
                error.name
            ),
            message=(
                "The requested operation "
                "could not be completed."
            ),
            error_code=f"HTTP_{status_code}"
        )
    )

    response.content_type = "text/html; charset=utf-8"

    return response


# ==========================================================
# UNEXPECTED ERRORS
# ==========================================================

def handle_unexpected_error(error: Exception):
    """Handle unexpected application failures."""

    current_app.logger.error(
        "Unexpected application error. "
        "Type: %s. Endpoint: %s",
        type(error).__name__,
        request.endpoint
    )

    return _render_error(
        500,
        "An unexpected error occurred. "
        "Please try again or contact the Administrator.",
        "INTERNAL_SERVER_ERROR"
    )


# ==========================================================
# ERROR HANDLER REGISTRATION
# ==========================================================

def register_error_handlers(app: Flask) -> None:
    """Register centralized Flask error handlers."""

    app.register_error_handler(
        AuthenticationError,
        handle_authentication_error
    )

    app.register_error_handler(
        DatabaseError,
        handle_database_error
    )

    app.register_error_handler(
        ApplicationError,
        handle_application_error
    )

    app.register_error_handler(
        CSRFError,
        handle_csrf_error
    )

    app.register_error_handler(
        HTTPException,
        handle_http_error
    )

    app.register_error_handler(
        Exception,
        handle_unexpected_error
    )
