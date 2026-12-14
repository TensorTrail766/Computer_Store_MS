
import os

from datetime import date
from decimal import Decimal
from uuid import uuid4

import pytest
import oracledb

from dotenv import load_dotenv

from application.exceptions import (
    ValidationError,
    ConflictError
)

load_dotenv()


# ==========================================================
# DATABASE FIXTURE
# ==========================================================

@pytest.fixture
def db():

    if os.getenv("RUN_DB_TESTS") != "YES":
        pytest.skip(
            "Requires explicit isolated-schema opt-in"
        )

    username = os.environ["DB_USER"]
    password = os.environ["DB_PASSWORD"]
    dsn = os.environ["DB_DSN"]

    if username.upper() != "FORQANI_TEST":
        pytest.fail(
            "Integration tests require FORQANI_TEST schema."
        )

    from application.repositories.queries import (
        staff_repository as repo
    )

    conn = oracledb.connect(
        user=username,
        password=password,
        dsn=dsn
    )

    try:

        conn.autocommit = False

        with conn.cursor() as cursor:

            cursor.execute("""
                SELECT SYS_CONTEXT(
                    'USERENV',
                    'SESSION_USER'
                )
                FROM dual
            """)

            if cursor.fetchone()[0] != "FORQANI_TEST":
                pytest.fail("Unsafe database connection.")

            cursor.execute("""
                SELECT SYS_CONTEXT(
                    'USERENV',
                    'CURRENT_SCHEMA'
                )
                FROM dual
            """)

            if cursor.fetchone()[0] != "FORQANI_TEST":
                pytest.fail("Unexpected database schema.")

        yield conn, repo

    finally:

        try:
            conn.rollback()
        finally:
            conn.close()


# ==========================================================
# EMPLOYEE FIXTURE
# ==========================================================

@pytest.fixture
def employee(db):

    conn, repo = db

    username = "test_" + uuid4().hex

    staff_id = repo.create_staff(
        conn,
        full_name="Repository Test",
        hire_date=date(2020, 1, 1),
        role="SALES",
        is_active=True,
        salary=Decimal("99999999999999999.99"),
        username=username,
        password_hash="$test$opaque-hash-one"
    )

    return staff_id, username


# ==========================================================
# TEST 01: STAFF CREATION AND CREDENTIALS
# ==========================================================

def test_creation_and_credentials(db, employee):

    conn, repo = db
    sid, username = employee

    assert isinstance(sid, int)
    assert sid > 0

    row = repo.find_by_id(conn, sid)

    assert row is not None
    assert row["staff_id"] == sid

    assert row["salary"] == Decimal(
        "99999999999999999.99"
    )

    assert row["created_at"] is not None
    assert row["last_login"] is None
    assert row["login_enabled"] is True
    assert "password_hash" not in row

    credentials = repo.find_credentials(
        conn,
        username
    )

    assert credentials is not None
    assert credentials.staff_id == sid
    assert credentials.username == username

    assert credentials.password_hash == (
        "$test$opaque-hash-one"
    )

    identity = repo.find_identity(conn, sid)

    assert identity.staff_id == sid
    assert identity.is_active is True
    assert identity.login_enabled is True

    assert not hasattr(
        identity,
        "password_hash"
    )


# ==========================================================
# TEST 02: NONEXISTENT STAFF
# ==========================================================

def test_nonexistent(db):

    conn, repo = db

    assert repo.find_by_id(conn, -1) is None

    assert repo.find_identity(conn, -1) is None

    assert repo.find_by_id_for_update(
        conn, -1
    ) is None

    assert repo.find_credentials(
        conn,
        uuid4().hex
    ) is None

    assert repo.update_role(
        conn,
        -1,
        "SALES"
    ) == 0


# ==========================================================
# TEST 03: USERNAME AND PARAMETER BINDING
# ==========================================================

def test_username_and_binding(db, employee):

    conn, repo = db
    sid, username = employee

    assert repo.username_exists(
        conn,
        username
    )

    assert not repo.username_exists(
        conn,
        username,
        sid
    )

    assert not repo.username_exists(
        conn,
        "' OR 1=1 --"
    )

    assert repo.find_credentials(
        conn,
        "' OR 1=1 --"
    ) is None

    assert repo.find_all(
        conn,
        search="' OR 1=1 --"
    ) == []

    rows = repo.find_all(
        conn,
        search=username,
        role="SALES",
        is_active=True,
        limit=1
    )

    assert len(rows) == 1
    assert rows[0]["staff_id"] == sid
    assert "password_hash" not in rows[0]


# ==========================================================
# TEST 04: PAGINATION VALIDATION
# ==========================================================

def test_invalid_pagination(db):

    conn, repo = db

    with pytest.raises(ValidationError):
        repo.find_all(conn, limit=101)

    with pytest.raises(ValidationError):
        repo.find_all(conn, limit=0)

    with pytest.raises(ValidationError):
        repo.find_all(conn, offset=-1)

    with pytest.raises(ValidationError):
        repo.find_all(conn, limit=True)

    with pytest.raises(ValidationError):
        repo.find_all(conn, offset=True)


# ==========================================================
# TEST 05: STAFF UPDATES
# ==========================================================

def test_updates(db, employee):

    conn, repo = db
    sid, username = employee

    locked_row = repo.find_by_id_for_update(
        conn,
        sid
    )

    assert locked_row["staff_id"] == sid

    affected = repo.update_staff(
        conn,
        sid,
        full_name="O'Neil",
        hire_date=date(2021, 1, 1),
        phone="123",
        address=None,
        position="Technician",
        salary=Decimal("1234.56")
    )

    assert affected == 1

    assert repo.update_password(
        conn,
        sid,
        "$test$opaque-hash-two"
    ) == 1

    assert repo.update_role(
        conn,
        sid,
        "MANAGER"
    ) == 1

    assert repo.update_status(
        conn,
        sid,
        False
    ) == 1

    row = repo.find_by_id(conn, sid)

    assert row["full_name"] == "O'Neil"
    assert row["salary"] == Decimal("1234.56")
    assert row["role"] == "MANAGER"
    assert row["is_active"] is False
    assert row["login_enabled"] is False

    credentials = repo.find_credentials(
        conn,
        username
    )

    assert credentials.password_hash == (
        "$test$opaque-hash-two"
    )

    assert repo.find_identity(
        conn,
        sid
    ).is_active is False

    assert repo.update_status(
        conn,
        sid,
        True
    ) == 1

    assert repo.find_identity(
        conn,
        sid
    ).is_active is True


# ==========================================================
# TEST 06: EMPLOYEE AND CUSTOMER LINKAGE
# ==========================================================

def test_party_link(db, employee):

    conn, repo = db
    sid, _ = employee

    with conn.cursor() as cursor:

        output = cursor.var(int)

        cursor.execute(
            """
            INSERT INTO parties (
                party_name,
                party_type,
                is_active
            )
            VALUES (
                :name,
                'CUSTOMER',
                1
            )
            RETURNING party_id INTO :out
            """,
            {
                "name": (
                    "Repository Test " + uuid4().hex
                ),
                "out": output
            }
        )

        party_id = output.getvalue()[0]

    assert repo.link_employee_party(
        conn,
        sid,
        party_id
    ) == 1

    assert repo.find_by_id(
        conn,
        sid
    )["party_id"] == party_id

    assert repo.link_employee_party(
        conn,
        sid,
        None
    ) == 1

    assert repo.find_by_id(
        conn,
        sid
    )["party_id"] is None


# ==========================================================
# TEST 07: TRANSACTION ROLLBACK
# ==========================================================

def test_rollback(db, employee):

    conn, repo = db
    sid, username = employee

    conn.rollback()

    assert repo.find_by_id(conn, sid) is None

    assert not repo.username_exists(
        conn,
        username
    )

    with conn.cursor() as cursor:

        cursor.execute(
            """
            SELECT COUNT(*)
            FROM audit_log
            WHERE table_name = 'STAFF'
              AND record_id = :sid
            """,
            {"sid": sid}
        )

        assert cursor.fetchone()[0] == 0


# ==========================================================
# TEST 08: DUPLICATE USERNAME
# ==========================================================

def test_duplicate_username_constraint(db, employee):

    conn, repo = db
    _, username = employee

    with pytest.raises(ConflictError):

        repo.create_staff(
            conn,
            full_name="Duplicate",
            hire_date=date(2020, 1, 1),
            role="SALES",
            is_active=True,
            username=username,
            password_hash="$test$duplicate"
        )


# ==========================================================
# TEST 09: EMPLOYEE WITHOUT LOGIN CREDENTIALS
# ==========================================================

def test_employee_without_credentials(db):

    conn, repo = db

    sid = repo.create_staff(
        conn,
        full_name="Employee Without Login",
        hire_date=date(2020, 1, 1),
        role="SALES",
        is_active=True
    )

    row = repo.find_by_id(conn, sid)

    assert row is not None
    assert row["username"] is None
    assert row["is_active"] is True
    assert row["login_enabled"] is False

    identity = repo.find_identity(conn, sid)

    assert identity.username is None
    assert identity.is_active is True
    assert identity.login_enabled is False


# ==========================================================
# TEST 10: CREDENTIAL ASSIGNMENT AND REMOVAL
# ==========================================================

def test_credential_management(db):

    conn, repo = db

    sid = repo.create_staff(
        conn,
        full_name="Credential Test",
        hire_date=date(2020, 1, 1),
        role="SALES",
        is_active=True
    )

    assert repo.find_identity(
        conn,
        sid
    ).login_enabled is False

    username = "test_" + uuid4().hex

    assert repo.update_credentials(
        conn,
        sid,
        username,
        "$test$opaque-hash"
    ) == 1

    assert repo.find_identity(
        conn,
        sid
    ).login_enabled is True

    credentials = repo.find_credentials(
        conn,
        username
    )

    assert credentials is not None
    assert credentials.staff_id == sid

    assert repo.update_credentials(
        conn,
        sid,
        None,
        None
    ) == 1

    assert repo.find_identity(
        conn,
        sid
    ).login_enabled is False

    assert repo.find_credentials(
        conn,
        username
    ) is None


# ==========================================================
# TEST 11: LOGIN STATUS
# ==========================================================

def test_login_status(db, employee):

    conn, repo = db
    sid, _ = employee

    assert repo.find_identity(
        conn,
        sid
    ).login_enabled is True

    assert repo.update_status(
        conn,
        sid,
        False
    ) == 1

    assert repo.find_identity(
        conn,
        sid
    ).login_enabled is False

    assert repo.update_status(
        conn,
        sid,
        True
    ) == 1

    assert repo.find_identity(
        conn,
        sid
    ).login_enabled is True


# ==========================================================
# TEST 12: PASSWORD HASH CONFIDENTIALITY
# ==========================================================

def test_password_hash_confidentiality(db, employee):

    conn, repo = db
    sid, username = employee

    row = repo.find_by_id(conn, sid)

    assert "password_hash" not in row

    rows = repo.find_all(
        conn,
        search=username
    )

    assert len(rows) == 1

    assert all(
        "password_hash" not in row
        for row in rows
    )

    identity = repo.find_identity(conn, sid)

    assert not hasattr(
        identity,
        "password_hash"
    )

    credentials = repo.find_credentials(
        conn,
        username
    )

    assert credentials.password_hash not in repr(
        credentials
    )
