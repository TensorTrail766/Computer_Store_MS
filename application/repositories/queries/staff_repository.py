"""Provisional integration: verify handler row mappings and DTO constructors before merge."""
from __future__ import annotations

from datetime import date
from decimal import Decimal
from typing import Any, Mapping

from oracledb import Connection
from application.contracts import StaffCredentials, StaffIdentity
from application.handlers.database_handler import fetch_one, fetch_all, fetch_scalar, execute

# Oracle NUMBER(19,2) has at most 17 integral digits. Fetch as text to avoid
# binary float precision loss even if the existing handler uses default fetches.
_DETAIL = """s.staff_id, s.full_name, s.phone, s.address, s.position,
    TO_CHAR(s.salary, 'FM99999999999999990D00',
            'NLS_NUMERIC_CHARACTERS=''.,''') AS salary,
    s.hire_date, s.username, s.role, s.is_active, s.party_id,
    CASE WHEN s.username IS NOT NULL AND s.password_hash IS NOT NULL
         AND s.is_active = 1 THEN 1 ELSE 0 END AS login_enabled"""
_HISTORY = """, (SELECT MIN(a.action_date) FROM audit_log a
    WHERE a.table_name = 'STAFF' AND a.record_id = s.staff_id
      AND a.action_type IN ('CREATE', 'INSERT')) AS created_at,
    (SELECT MAX(a.action_date) FROM audit_log a
    WHERE a.table_name = 'STAFF' AND a.record_id = s.staff_id
      AND a.action_type = 'LOGIN_SUCCESS') AS last_login"""


def _mapping(row: Mapping[str, Any]) -> dict[str, Any]:
    # Assumes handler returns mapping rows (case may vary).
    return {key.lower(): value for key, value in row.items()}


def _detail(row: Mapping[str, Any]) -> dict[str, Any]:
    result = _mapping(row)
    result['salary'] = None if result['salary'] is None else Decimal(result['salary'])
    result['is_active'] = bool(result['is_active'])
    result['login_enabled'] = bool(result['login_enabled'])
    return result


def find_credentials(connection: Connection, username: str) -> StaffCredentials | None:
    row = fetch_one(connection, """SELECT staff_id, username, password_hash, role,
        full_name, is_active FROM staff WHERE username = :username""", {'username': username})
    if row is None:
        return None
    data = _mapping(row)
    data['is_active'] = bool(data['is_active'])
    # Proposed constructor; actual contracts.py must be checked.
    return StaffCredentials(**data)


def find_identity(connection: Connection, staff_id: int) -> StaffIdentity | None:
    row = fetch_one(connection, """SELECT staff_id, full_name, username, role, is_active
        FROM staff WHERE staff_id = :staff_id""", {'staff_id': staff_id})
    if row is None:
        return None
    data = _mapping(row)
    data['is_active'] = bool(data['is_active'])
    return StaffIdentity(**data)


def find_by_id(connection: Connection, staff_id: int) -> dict[str, Any] | None:
    row = fetch_one(connection, f"SELECT {_DETAIL}{_HISTORY} FROM staff s WHERE s.staff_id = :staff_id",
                    {'staff_id': staff_id})
    return None if row is None else _detail(row)


def find_all(connection: Connection, *, search: str | None = None,
             role: str | None = None, is_active: bool | None = None,
             offset: int = 0, limit: int = 50) -> list[dict[str, Any]]:
    if type(offset) is not int or offset < 0 or type(limit) is not int or not 1 <= limit <= 100:
        raise ValueError('offset must be nonnegative; limit must be 1–100')
    predicates = []
    params: dict[str, Any] = {'offset': offset, 'limit': limit}
    if search:
        predicates.append("(INSTR(LOWER(s.full_name), LOWER(:search)) > 0 OR INSTR(LOWER(s.username), LOWER(:search)) > 0)")
        params['search'] = search
    if role is not None:
        predicates.append('s.role = :role')
        params['role'] = role
    if is_active is not None:
        predicates.append('s.is_active = :is_active')
        params['is_active'] = int(is_active)
    where = ' WHERE ' + ' AND '.join(predicates) if predicates else ''
    sql = f"SELECT {_DETAIL}{_HISTORY} FROM staff s{where} ORDER BY s.staff_id OFFSET :offset ROWS FETCH NEXT :limit ROWS ONLY"
    return [_detail(row) for row in fetch_all(connection, sql, params)]


def username_exists(connection: Connection, username: str, exclude_staff_id: int | None = None) -> bool:
    sql = 'SELECT COUNT(1) FROM staff WHERE username = :username'
    params: dict[str, Any] = {'username': username}
    if exclude_staff_id is not None:
        sql += ' AND staff_id <> :exclude_staff_id'
        params['exclude_staff_id'] = exclude_staff_id
    return bool(fetch_scalar(connection, sql, params))


def create_staff(connection: Connection, *, full_name: str, hire_date: date,
                 role: str, is_active: bool, phone: str | None = None,
                 address: str | None = None, position: str | None = None,
                 salary: Decimal | None = None, username: str | None = None,
                 password_hash: str | None = None) -> int:
    params = dict(full_name=full_name, hire_date=hire_date, role=role,
                  is_active=int(is_active), phone=phone, address=address,
                  position=position, salary=salary, username=username,
                  password_hash=password_hash)
    # Isolated fallback for OUT binds; replace with verified handler API if available.
    # No commit, connection acquisition, or exception translation here.
    with connection.cursor() as cursor:
        out = cursor.var(int)
        params['staff_id_out'] = out
        cursor.execute("""INSERT INTO staff (full_name, hire_date, role, is_active,
            phone, address, position, salary, username, password_hash)
            VALUES (:full_name, :hire_date, :role, :is_active, :phone, :address,
                    :position, :salary, :username, :password_hash)
            RETURNING staff_id INTO :staff_id_out""", params)
        values = out.getvalue()
        if not isinstance(values, list) or len(values) != 1 or values[0] is None:
            raise RuntimeError('Expected one generated staff ID; roll back transaction')
        return int(values[0])


def update_staff(connection: Connection, staff_id: int, *, full_name: str,
                 hire_date: date, phone: str | None, address: str | None,
                 position: str | None, salary: Decimal | None) -> int:
    """Replace profile fields; credentials, role, status and party are separate."""
    return execute(connection, """UPDATE staff SET full_name = :full_name,
        hire_date = :hire_date, phone = :phone, address = :address,
        position = :position, salary = :salary WHERE staff_id = :staff_id""",
        dict(staff_id=staff_id, full_name=full_name, hire_date=hire_date,
             phone=phone, address=address, position=position, salary=salary))


def update_password(connection: Connection, staff_id: int, password_hash: str) -> int:
    return execute(connection, 'UPDATE staff SET password_hash = :password_hash WHERE staff_id = :staff_id',
                   dict(staff_id=staff_id, password_hash=password_hash))


def update_status(connection: Connection, staff_id: int, is_active: bool) -> int:
    return execute(connection, 'UPDATE staff SET is_active = :is_active WHERE staff_id = :staff_id',
                   dict(staff_id=staff_id, is_active=int(is_active)))


def update_role(connection: Connection, staff_id: int, role: str) -> int:
    return execute(connection, 'UPDATE staff SET role = :role WHERE staff_id = :staff_id',
                   dict(staff_id=staff_id, role=role))


def find_by_id_for_update(connection: Connection, staff_id: int) -> dict[str, Any] | None:
    row = fetch_one(connection, f'SELECT {_DETAIL} FROM staff s WHERE s.staff_id = :staff_id FOR UPDATE OF s.staff_id',
                    {'staff_id': staff_id})
    if row is None:
        return None
    # Lock acquired on base STAFF row, retained on the connection. Fetch audit separately.
    return find_by_id(connection, staff_id)


def link_employee_party(connection: Connection, staff_id: int, party_id: int | None) -> int:
    return execute(connection, 'UPDATE staff SET party_id = :party_id WHERE staff_id = :staff_id',
                   dict(staff_id=staff_id, party_id=party_id))
