
from werkzeug.security import (
    generate_password_hash,
    check_password_hash
)

from application.exceptions import ValidationError


HASH_METHOD = "scrypt:32768:8:3"


MIN_PASSWORD_LENGTH = 4
MAX_PASSWORD_LENGTH = 256


def hash_password(password: str) -> str:

    if not isinstance(password, str):
        raise ValidationError("Invalid password.")

    if not MIN_PASSWORD_LENGTH <= len(password) <= MAX_PASSWORD_LENGTH:
        raise ValidationError(
            f"Password must contain "
            f"{MIN_PASSWORD_LENGTH} to "
            f"{MAX_PASSWORD_LENGTH} characters."
        )

    return generate_password_hash(
        password,
        method=HASH_METHOD,
        salt_length=16
    )


def verify_password(
    stored_hash: str | None,
    password: str
) -> bool:

    if not stored_hash or not isinstance(password, str):
        return False

    if not password or len(password) > 256:
        return False

    if not stored_hash.startswith("scrypt:"):
        return False

    try:
        return check_password_hash(
            stored_hash,
            password
        )
    except (ValueError, TypeError):
        return False
