
from typing import Any

import oracledb

from application.exceptions import DatabaseError


def _row_to_dict(columns, row) -> dict:
    """Convert an Oracle result row into a dictionary."""

    return dict(zip(columns, row))


def fetch_one(
    connection,
    sql: str,
    params: dict | None = None
) -> dict | None:
    """Retrieve a single database record."""

    try:
        with connection.cursor() as cursor:

            cursor.execute(sql, params or {})

            row = cursor.fetchone()

            if row is None:
                return None

            columns = [
                column[0].lower()
                for column in cursor.description
            ]

            return _row_to_dict(columns, row)

    except oracledb.Error as error:
        raise DatabaseError() from error


def fetch_all(
    connection,
    sql: str,
    params: dict | None = None
) -> list[dict]:
    """Retrieve multiple database records."""

    try:
        with connection.cursor() as cursor:

            cursor.execute(sql, params or {})

            columns = [
                column[0].lower()
                for column in cursor.description
            ]

            return [
                _row_to_dict(columns, row)
                for row in cursor.fetchall()
            ]

    except oracledb.Error as error:
        raise DatabaseError() from error


def fetch_scalar(
    connection,
    sql: str,
    params: dict | None = None
) -> Any:
    """Retrieve the first column of the first record."""

    try:
        with connection.cursor() as cursor:

            cursor.execute(sql, params or {})

            row = cursor.fetchone()

            return row[0] if row is not None else None

    except oracledb.Error as error:
        raise DatabaseError() from error


def execute(
    connection,
    sql: str,
    params: dict | None = None
) -> int:
    """Execute a DML statement without committing."""

    try:
        with connection.cursor() as cursor:

            cursor.execute(sql, params or {})

            return cursor.rowcount

    except oracledb.Error as error:
        raise DatabaseError() from error


def execute_many(
    connection,
    sql: str,
    params_list: list[dict]
) -> int:
    """Execute a parameterized DML statement in bulk."""

    if not params_list:
        return 0

    try:
        with connection.cursor() as cursor:

            cursor.executemany(sql, params_list)

            return cursor.rowcount

    except oracledb.Error as error:
        raise DatabaseError() from error
