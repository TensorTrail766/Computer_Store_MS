
import os
from datetime import date
from decimal import Decimal
from uuid import uuid4

import pytest

from application.exceptions import (
    ValidationError,
    ConflictError
)

@pytest.fixture
def db():
    if os.getenv('FCSMS_TEST_ISOLATED') != 'YES':
        pytest.skip('Requires explicit isolated-schema opt-in')
    import oracledb
    from application.repositories.queries import staff_repository as repo
    conn = oracledb.connect(user=os.environ['FCSMS_TEST_USER'],
                            password=os.environ['FCSMS_TEST_PASSWORD'],
                            dsn=os.environ['FCSMS_TEST_DSN'])
    try:
        conn.autocommit = False
        with conn.cursor() as cur:
            cur.execute("SELECT SYS_CONTEXT('USERENV','SESSION_USER') FROM dual")
            assert cur.fetchone()[0] == os.environ['FCSMS_TEST_USER'].upper()
        yield conn, repo
    finally:
        conn.rollback()
        conn.close()


@pytest.fixture
def employee(db):
    conn, repo = db
    username = 'test_' + uuid4().hex
    # Opaque synthetic hash fixture, never a plaintext production password.
    staff_id = repo.create_staff(conn, full_name='Repository Test',
        hire_date=date(2020, 1, 1), role='SALES', is_active=True,
        salary=Decimal('99999999999999999.99'), username=username,
        password_hash='$test$opaque-hash-one')
    return staff_id, username


def test_creation_and_credentials(db, employee):
    conn, repo = db
    sid, username = employee
    assert isinstance(sid, int) and sid > 0
    row = repo.find_by_id(conn, sid)
    assert row['staff_id'] == sid
    assert row['salary'] == Decimal('99999999999999999.99')
    assert row['created_at'] is not None
    assert row['last_login'] is None
    assert row['login_enabled'] is True
    assert 'password_hash' not in row
    credentials = repo.find_credentials(conn, username)
    assert credentials.staff_id == sid
    assert credentials.password_hash == '$test$opaque-hash-one'
    assert repo.find_identity(conn, sid).staff_id == sid
    assert not hasattr(repo.find_identity(conn, sid), 'password_hash')


def test_nonexistent(db):
    conn, repo = db
    assert repo.find_by_id(conn, -1) is None
    assert repo.find_identity(conn, -1) is None
    assert repo.find_by_id_for_update(conn, -1) is None
    assert repo.find_credentials(conn, uuid4().hex) is None
    assert repo.update_role(conn, -1, 'SALES') == 0


def test_username_and_binding(db, employee):
    conn, repo = db
    sid, username = employee
    assert repo.username_exists(conn, username)
    assert not repo.username_exists(conn, username, sid)
    assert not repo.username_exists(conn, "' OR 1=1 --")
    assert repo.find_credentials(conn, "' OR 1=1 --") is None
    assert repo.find_all(conn, search="' OR 1=1 --") == []
    rows = repo.find_all(conn, search=username, role='SALES', is_active=True, limit=1)
    assert len(rows) == 1 and rows[0]['staff_id'] == sid
    assert 'password_hash' not in rows[0]
    with pytest.raises(ValueError):
        repo.find_all(conn, limit=101)


def test_updates(db, employee):
    conn, repo = db
    sid, username = employee
    assert repo.find_by_id_for_update(conn, sid)['staff_id'] == sid
    assert repo.update_staff(conn, sid, full_name="O'Neil", hire_date=date(2021, 1, 1),
        phone='123', address=None, position='Technician', salary=Decimal('1234.56')) == 1
    assert repo.update_password(conn, sid, '$test$opaque-hash-two') == 1
    assert repo.update_role(conn, sid, 'MANAGER') == 1
    assert repo.update_status(conn, sid, False) == 1
    row = repo.find_by_id(conn, sid)
    assert row['full_name'] == "O'Neil" and row['salary'] == Decimal('1234.56')
    assert row['role'] == 'MANAGER' and not row['is_active']
    assert repo.find_credentials(conn, username).password_hash == '$test$opaque-hash-two'
    assert not repo.find_identity(conn, sid).is_active
    assert repo.update_status(conn, sid, True) == 1
    assert repo.find_identity(conn, sid).is_active


def test_party_link(db, employee):
    conn, repo = db
    sid, _ = employee
    with conn.cursor() as cur:
        out = cur.var(int)
        cur.execute("""INSERT INTO parties (party_name, party_type, is_active)
            VALUES (:name, 'CUSTOMER', 1) RETURNING party_id INTO :out""",
            {'name': 'Repository Test ' + uuid4().hex, 'out': out})
        party_id = out.getvalue()[0]
    assert repo.link_employee_party(conn, sid, party_id) == 1
    assert repo.find_by_id(conn, sid)['party_id'] == party_id
    assert repo.link_employee_party(conn, sid, None) == 1
    assert repo.find_by_id(conn, sid)['party_id'] is None


def test_rollback(db, employee):
    conn, repo = db
    sid, username = employee
    conn.rollback()
    assert repo.find_by_id(conn, sid) is None
    assert not repo.username_exists(conn, username)
    with conn.cursor() as cur:
        cur.execute("SELECT COUNT(1) FROM audit_log WHERE table_name='STAFF' AND record_id=:sid", {'sid': sid})
        assert cur.fetchone()[0] == 0


def test_duplicate_username_constraint(db, employee):
    conn, repo = db
    _, username = employee
    import oracledb
    # create_staff currently uses the raw cursor fallback, so raw Oracle error expected.
    with pytest.raises(oracledb.IntegrityError) as exc:
        repo.create_staff(conn, full_name='Duplicate', hire_date=date(2020, 1, 1),
            role='SALES', is_active=True, username=username, password_hash='$test$duplicate')
    assert exc.value.args[0].code == 1
