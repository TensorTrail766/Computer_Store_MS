
class ApplicationError(Exception):
    """Base exception for expected application errors."""

    status_code = 400
    code = "APPLICATION_ERROR"
    default_message = "The operation could not be completed."

    def __init__(self, message=None):
        self.message = message or self.default_message
        super().__init__(self.message)


class AuthenticationError(ApplicationError):
    status_code = 401
    code = "AUTHENTICATION_ERROR"
    default_message = "Invalid username or password."


class AccountDeactivatedError(AuthenticationError):
    code = "ACCOUNT_DEACTIVATED"
    default_message = (
        "Your account has been deactivated. "
        "Please contact the Administrator."
    )


class AuthorizationError(ApplicationError):
    status_code = 403
    code = "ACCESS_DENIED"
    default_message = "You are not authorized to perform this action."


class NotFoundError(ApplicationError):
    status_code = 404
    code = "NOT_FOUND"
    default_message = "The requested record was not found."


class ConflictError(ApplicationError):
    status_code = 409
    code = "CONFLICT"
    default_message = "The operation conflicts with existing records."


class ValidationError(ApplicationError):
    status_code = 422
    code = "VALIDATION_ERROR"
    default_message = "The submitted data is invalid."


class RateLimitError(ApplicationError):
    status_code = 429
    code = "RATE_LIMIT_EXCEEDED"
    default_message = "Too many attempts. Please try again later."


class DatabaseError(ApplicationError):
    status_code = 500
    code = "DATABASE_ERROR"
    default_message = "A database operation could not be completed."

class AccountLockedError(RateLimitError):
    code = "ACCOUNT_LOCKED"
    default_message = (
        "Too many failed login attempts. "
        "Please try again later."
    )