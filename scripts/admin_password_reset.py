
from getpass import getpass

from application import create_app
from application.repositories import transaction
from application.exceptions import ValidationError

from application.security.password import (
    hash_password,
    MIN_PASSWORD_LENGTH,
    MAX_PASSWORD_LENGTH
)


def reset_admin_password():

    username = input("Admin username: ").strip()

    if not username or len(username) > 80:
        print("Invalid administrator username.")
        return

    password = getpass("New password: ")
    confirmation = getpass("Confirm password: ")

    if password != confirmation:
        print("Passwords do not match.")
        return

    if not MIN_PASSWORD_LENGTH <= len(password) <= MAX_PASSWORD_LENGTH:
        print(
            f"Password must contain "
            f"{MIN_PASSWORD_LENGTH} to "
            f"{MAX_PASSWORD_LENGTH} characters."
        )
        return

    password_hash = hash_password(password)

    app = create_app()

    with app.app_context():
        with transaction() as connection:
            with connection.cursor() as cursor:

                cursor.execute(
                    """
                    UPDATE STAFF
                    SET password_hash = :password_hash
                    WHERE username = :username
                    AND role = 'ADMIN'
                    AND is_active = 1
                    """,
                    password_hash=password_hash,
                    username=username
                )

                if cursor.rowcount != 1:
                    raise ValidationError(
                        "Active administrator not found."
                    )

    print("Administrator password reset successfully.")


if __name__ == "__main__":
    try:
        reset_admin_password()
    except ValidationError as error:
        raise SystemExit(str(error)) from None
