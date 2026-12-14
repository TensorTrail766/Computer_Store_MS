
import pytest

from application.exceptions import ValidationError

from application.repositories.queries import (
    audit_repository
)

from tests.test_db.test_staff_repository import (
    db,
    employee
)


def test_successful_login(db, employee):

    conn, _ = db
    staff_id, _ = employee

    audit_id = audit_repository.record_login_success(
        conn,
        staff_id
    )

    assert isinstance(audit_id, int)
    assert audit_id > 0

    assert audit_repository.get_last_login(
        conn,
        staff_id
    ) is not None


def test_failed_logins(db, employee):

    conn, _ = db
    staff_id, _ = employee

    for _ in range(5):
        audit_repository.record_login_failure(
            conn,
            staff_id
        )

    assert audit_repository.count_failed_logins(
        conn,
        staff_id
    ) == 5


def test_success_resets_failure_count(db, employee):

    conn, _ = db
    staff_id, _ = employee

    audit_repository.record_login_failure(
        conn,
        staff_id
    )

    audit_repository.record_login_success(
        conn,
        staff_id
    )

    assert audit_repository.count_failed_logins(
        conn,
        staff_id
    ) == 0


def test_account_lock(db, employee):

    conn, _ = db
    staff_id, _ = employee

    audit_repository.record_account_locked(
        conn,
        staff_id
    )

    assert audit_repository.get_latest_security_event(
        conn,
        staff_id,
        "ACCOUNT_LOCKED"
    ) is not None


def test_unknown_user(db):

    conn, _ = db

    audit_id = audit_repository.record_login_failure(
        conn,
        None
    )

    assert audit_id > 0


def test_invalid_event(db, employee):

    conn, _ = db
    staff_id, _ = employee

    with pytest.raises(ValidationError):

        audit_repository.get_latest_security_event(
            conn,
            staff_id,
            "INVALID_EVENT"
        )


def test_invalid_window(db, employee):

    conn, _ = db
    staff_id, _ = employee

    with pytest.raises(ValidationError):

        audit_repository.count_failed_logins(
            conn,
            staff_id,
            0
        )


def test_audit_rollback(db, employee):

    conn, _ = db
    staff_id, _ = employee

    audit_id = audit_repository.record_login_success(
        conn,
        staff_id
    )

    conn.rollback()

    with conn.cursor() as cursor:

        cursor.execute(
            """
            SELECT COUNT(*)
            FROM audit_log
            WHERE audit_id = :audit_id
            """,
            {"audit_id": audit_id}
        )

        assert cursor.fetchone()[0] == 0
