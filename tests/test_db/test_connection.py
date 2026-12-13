import sys
from pathlib import Path

# Allow direct execution of this test file outside pytest
sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from application import create_app
from application.repositories.connection import get_connection


def main():
    app = create_app()

    with app.app_context():
        with get_connection() as connection:
            with connection.cursor() as cursor:

                cursor.execute("SELECT USER FROM dual")
                username = cursor.fetchone()[0]

                cursor.execute("""
                    SELECT COUNT(*)
                    FROM user_tables
                """)
                tables = cursor.fetchone()[0]

                print("Database connected successfully.")
                print(f"Schema: {username}")
                print(f"Tables: {tables}")


if __name__ == "__main__":
    main()