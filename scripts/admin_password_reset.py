from getpass import getpass

from application import create_app
from application.repositories.connection import transaction
from application.security.password import hash_password


def reset_admin_password():

    username = input("Admin username: ").strip()

    password = getpass("New password: ")
    confirmation = getpass("Confirm password: ")

    if password != confirmation:
        print("Passwords do not match.")
        return

    if len(password) <=7 :
        print("Password must contain at least 7 characters.")
        return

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
                    password_hash=hash_password(password),
                    username=username
                )

                if cursor.rowcount != 1:
                    raise ValueError(
                        "Active administrator not found."
                    )

    print("Administrator password reset successfully.")


if __name__ == "__main__":
    reset_admin_password()