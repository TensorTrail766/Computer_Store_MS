from __future__ import annotations

from datetime import date
from decimal import Decimal
from typing import Any, Mapping

from oracledb import Connection

from application.contracts import (
    StaffCredentials,
    StaffIdentity
)

from application.exceptions import ValidationError

from application.handlers.database_handler import (
    fetch_one,
    fetch_all,
    fetch_scalar,
    execute,
    execute_returning_id
)


# ==========================================================
# SQL PROJECTIONS
# ==========================================================

_DETAIL = """
    s.staff_id,
    s.full_name,
    s.phone,
    s.address,
    s.position,
    TO_CHAR(
        s.salary,
        'FM99999999999999990D00',
        'NLS_NUMERIC_CHARACTERS=''.,'''
    ) AS salary,
    s.hire_date,
    s.username,
    s.role,
    s.is_active,
    s.party_id,
    CASE
        WHEN s.username IS NOT NULL
         AND s.password_hash IS NOT NULL
         AND s.is_active = 1
        THEN 1
        ELSE 0
    END AS login_enabled
"""


_HISTORY = """
    ,
    (
        SELECT MIN(a.action_date)
        FROM audit_log a
        WHERE a.table_name = 'STAFF'
          AND a.record_id = s.staff_id
          AND a.action_type IN ('CREATE', 'INSERT')
    ) AS created_at,
    (
        SELECT MAX(a.action_date)
        FROM audit_log a
        WHERE a.table_name = 'STAFF'
          AND a.record_id = s.staff_id
          AND a.action_type = 'LOGIN_SUCCESS'
    ) AS last_login
"""


# ==========================================================
# INTERNAL HELPER FUNCTIONS
# ==========================================================

def _mapping(
    row: Mapping[str, Any]
) -> dict[str, Any]:
    """Normalize database column names."""

    return {
        key.lower(): value
        for key, value in row.items()
    }


def _detail(
    row: Mapping[str, Any]
) -> dict[str, Any]:
    """Normalize staff details and monetary values."""

    result = _mapping(row)

    result["salary"] = (
        None
        if result["salary"] is None
        else Decimal(result["salary"])
    )

    result["is_active"] = bool(result["is_active"])

    result["login_enabled"] = bool(
        result["login_enabled"]
    )

    return result


# ==========================================================
# AUTHENTICATION QUERIES
# ==========================================================

def find_credentials(
    connection: Connection,
    username: str
) -> StaffCredentials | None:
    """Retrieve credentials required for authentication."""

    row = fetch_one(
        connection,
        """
        SELECT
            staff_id,
            full_name,
            username,
            password_hash,
            role,
            is_active
        FROM staff
        WHERE username = :username
        """,
        {"username": username}
    )

    if row is None:
        return None

    data = _mapping(row)

    data["is_active"] = bool(data["is_active"])

    return StaffCredentials(**data)


def find_identity(
    connection: Connection,
    staff_id: int
) -> StaffIdentity | None:
    """Retrieve staff identity without exposing credentials."""

    row = fetch_one(
        connection,
        """
        SELECT
            staff_id,
            full_name,
            username,
            role,
            is_active,
            CASE
                WHEN username IS NOT NULL
                 AND password_hash IS NOT NULL
                 AND is_active = 1
                THEN 1
                ELSE 0
            END AS login_enabled
        FROM staff
        WHERE staff_id = :staff_id
        """,
        {"staff_id": staff_id}
    )

    if row is None:
        return None

    data = _mapping(row)

    data["is_active"] = bool(data["is_active"])

    data["login_enabled"] = bool(
        data["login_enabled"]
    )

    return StaffIdentity(**data)


# ==========================================================
# STAFF RETRIEVAL
# ==========================================================

def find_by_id(
    connection: Connection,
    staff_id: int
) -> dict[str, Any] | None:
    """Retrieve complete non-sensitive staff details."""

    row = fetch_one(
        connection,
        f"""
        SELECT {_DETAIL}{_HISTORY}
        FROM staff s
        WHERE s.staff_id = :staff_id
        """,
        {"staff_id": staff_id}
    )

    if row is None:
        return None

    return _detail(row)


def find_all(
    connection: Connection,
    *,
    search: str | None = None,
    role: str | None = None,
    is_active: bool | None = None,
    offset: int = 0,
    limit: int = 50
) -> list[dict[str, Any]]:
    """Retrieve filtered and paginated staff records."""

    if (
        type(offset) is not int
        or offset < 0
        or type(limit) is not int
        or not 1 <= limit <= 100
    ):
        raise ValidationError(
            "Offset must be nonnegative; "
            "limit must be 1-100."
        )

    predicates = []

    params: dict[str, Any] = {
        "offset": offset,
        "limit": limit
    }

    if search:
        predicates.append(
            """
            (
                INSTR(
                    LOWER(s.full_name),
                    LOWER(:search)
                ) > 0
                OR
                INSTR(
                    LOWER(s.username),
                    LOWER(:search)
                ) > 0
            )
            """
        )

        params["search"] = search

    if role is not None:
        predicates.append("s.role = :role")
        params["role"] = role

    if is_active is not None:
        predicates.append(
            "s.is_active = :is_active"
        )

        params["is_active"] = int(is_active)

    where = (
        " WHERE " + " AND ".join(predicates)
        if predicates
        else ""
    )

    sql = f"""
        SELECT {_DETAIL}{_HISTORY}
        FROM staff s
        {where}
        ORDER BY s.staff_id
        OFFSET :offset ROWS
        FETCH NEXT :limit ROWS ONLY
    """

    rows = fetch_all(
        connection,
        sql,
        params
    )

    return [_detail(row) for row in rows]


def username_exists(
    connection: Connection,
    username: str,
    exclude_staff_id: int | None = None
) -> bool:
    """Check whether a username is already assigned."""

    sql = """
        SELECT COUNT(1)
        FROM staff
        WHERE username = :username
    """

    params: dict[str, Any] = {
        "username": username
    }

    if exclude_staff_id is not None:
        sql += """
            AND staff_id <> :exclude_staff_id
        """

        params["exclude_staff_id"] = (
            exclude_staff_id
        )

    return bool(
        fetch_scalar(
            connection,
            sql,
            params
        )
    )


def find_by_id_for_update(
    connection: Connection,
    staff_id: int
) -> dict[str, Any] | None:
    """Lock a staff record for transactional modification."""

    row = fetch_one(
        connection,
        """
        SELECT staff_id
        FROM staff
        WHERE staff_id = :staff_id
        FOR UPDATE
        """,
        {"staff_id": staff_id}
    )

    if row is None:
        return None

    return find_by_id(connection, staff_id)


# ==========================================================
# STAFF CREATION
# ==========================================================

def create_staff(
    connection: Connection,
    *,
    full_name: str,
    hire_date: date,
    role: str,
    is_active: bool,
    phone: str | None = None,
    address: str | None = None,
    position: str | None = None,
    salary: Decimal | None = None,
    username: str | None = None,
    password_hash: str | None = None
) -> int:
    """Create a staff record and return its generated ID."""

    sql = """
        INSERT INTO staff (
            full_name,
            hire_date,
            role,
            is_active,
            phone,
            address,
            position,
            salary,
            username,
            password_hash
        )
        VALUES (
            :full_name,
            :hire_date,
            :role,
            :is_active,
            :phone,
            :address,
            :position,
            :salary,
            :username,
            :password_hash
        )
        RETURNING staff_id INTO :staff_id_out
    """

    params = {
        "full_name": full_name,
        "hire_date": hire_date,
        "role": role,
        "is_active": int(is_active),
        "phone": phone,
        "address": address,
        "position": position,
        "salary": salary,
        "username": username,
        "password_hash": password_hash
    }

    return execute_returning_id(
        connection,
        sql,
        params,
        "staff_id_out"
    )


# ==========================================================
# STAFF PROFILE MODIFICATION
# ==========================================================

def update_staff(
    connection: Connection,
    staff_id: int,
    *,
    full_name: str,
    hire_date: date,
    phone: str | None,
    address: str | None,
    position: str | None,
    salary: Decimal | None
) -> int:
    """Update ordinary employee profile information."""

    return execute(
        connection,
        """
        UPDATE staff
        SET
            full_name = :full_name,
            hire_date = :hire_date,
            phone = :phone,
            address = :address,
            position = :position,
            salary = :salary
        WHERE staff_id = :staff_id
        """,
        {
            "staff_id": staff_id,
            "full_name": full_name,
            "hire_date": hire_date,
            "phone": phone,
            "address": address,
            "position": position,
            "salary": salary
        }
    )


# ==========================================================
# CREDENTIAL MANAGEMENT
# ==========================================================

def update_credentials(
    connection: Connection,
    staff_id: int,
    username: str | None,
    password_hash: str | None
) -> int:
    """Assign, replace or remove login credentials."""

    return execute(
        connection,
        """
        UPDATE staff
        SET
            username = :username,
            password_hash = :password_hash
        WHERE staff_id = :staff_id
        """,
        {
            "staff_id": staff_id,
            "username": username,
            "password_hash": password_hash
        }
    )


def update_password(
    connection: Connection,
    staff_id: int,
    password_hash: str
) -> int:
    """Replace the existing password hash."""

    return execute(
        connection,
        """
        UPDATE staff
        SET password_hash = :password_hash
        WHERE staff_id = :staff_id
        """,
        {
            "staff_id": staff_id,
            "password_hash": password_hash
        }
    )


# ==========================================================
# ACCOUNT STATUS AND ROLE
# ==========================================================

def update_status(
    connection: Connection,
    staff_id: int,
    is_active: bool
) -> int:
    """Activate or deactivate a staff account."""

    return execute(
        connection,
        """
        UPDATE staff
        SET is_active = :is_active
        WHERE staff_id = :staff_id
        """,
        {
            "staff_id": staff_id,
            "is_active": int(is_active)
        }
    )


def update_role(
    connection: Connection,
    staff_id: int,
    role: str
) -> int:
    """Update the assigned staff role."""

    return execute(
        connection,
        """
        UPDATE staff
        SET role = :role
        WHERE staff_id = :staff_id
        """,
        {
            "staff_id": staff_id,
            "role": role
        }
    )


# ==========================================================
# EMPLOYEE AND CUSTOMER LINKAGE
# ==========================================================

def link_employee_party(
    connection: Connection,
    staff_id: int,
    party_id: int | None
) -> int:
    """Assign or remove an employee's party linkage."""

    return execute(
        connection,
        """
        UPDATE staff
        SET party_id = :party_id
        WHERE staff_id = :staff_id
        """,
        {
            "staff_id": staff_id,
            "party_id": party_id
        }
    )
