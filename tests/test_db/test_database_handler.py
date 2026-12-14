
from application import create_app

from application.repositories import get_connection

from application.handlers import (
    fetch_one,
    fetch_all,
    fetch_scalar
)


def main():

    app = create_app()

    with app.app_context():
        with get_connection() as connection:

            # Test 1: Single record
            result = fetch_one(
                connection,
                "SELECT USER AS username FROM dual"
            )

            assert result is not None
            assert "username" in result

            print("fetch_one: PASSED")
            print(result)

            # Test 2: Multiple records
            tables = fetch_all(
                connection,
                """
                SELECT table_name
                FROM user_tables
                ORDER BY table_name
                """
            )

            assert isinstance(tables, list)
            assert len(tables) > 0

            print("fetch_all: PASSED")
            print(f"Tables found: {len(tables)}")

            # Test 3: Scalar value
            count = fetch_scalar(
                connection,
                "SELECT COUNT(*) FROM user_tables"
            )

            assert count == len(tables)

            print("fetch_scalar: PASSED")

            # Test 4: Parameter binding
            value = fetch_scalar(
                connection,
                "SELECT :value FROM dual",
                {"value": 100}
            )

            assert value == 100

            print("Parameter binding: PASSED")

            # Test 5: Empty result
            result = fetch_one(
                connection,
                "SELECT 1 FROM dual WHERE 1 = 0"
            )

            assert result is None

            print("Empty result handling: PASSED")

    print("All read-handler tests passed.")


if __name__ == "__main__":
    main()
