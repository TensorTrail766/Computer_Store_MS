
from werkzeug.security import (
    generate_password_hash,
    check_password_hash
)

from application.exceptions import ValidationError


HASH_METHOD = "scrypt:32768:8:3"


def hash_password(password: str) -> str:
    if not isinstance(password, str) or not password:
        raise ValidationError("Password is required.")

    if len(password) > 256:
        raise ValidationError("Password is too long.")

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
