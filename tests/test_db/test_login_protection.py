
import pytest

from flask import Flask

from application.exceptions import (
    AccountLockedError
)

from application.security import (
    login_protection as protection
)

from application.repositories.queries import (
    audit_repository,
    staff_repository
)

from tests.test_db.test_staff_repository import (
    db,
    employee
)


@pytest.fixture
def security_context():

    app = Flask(__name__)

    app.config.update(
        LOGIN_MAX_ATTEMPTS=5,
        LOGIN_ATTEMPT_WINDOW=900,
        LOGIN_LOCK_DURATION=900
    )

    with app.app_context():
        yield


def test_initial_status(
    db,
    employee,
    security_context
):

    conn, _ = db
    sid, _ = employee

    assert not protection.is_account_locked(
        conn, sid
    )

    assert protection.get_failed_attempts(
        conn, sid
    ) == 0


def test_failed_attempts(
    db,
    employee,
    security_context
):

    conn, _ = db
    sid, _ = employee

    for attempt in range(1, 5):

        locked = protection.register_failed_attempt(
            conn, sid
        )

        assert locked is False

        assert protection.get_failed_attempts(
            conn, sid
        ) == attempt


def test_account_lock(
    db,
    employee,
    security_context
):

    conn, _ = db
    sid, _ = employee

    for _ in range(5):

        locked = protection.register_failed_attempt(
            conn, sid
        )

    assert locked is True

    assert protection.is_account_locked(
        conn, sid
    )

    assert protection.get_lock_expiration(
        conn, sid
    ) is not None

    assert protection.get_remaining_lock_seconds(
        conn, sid
    ) > 0


def test_locked_account_rejection(
    db,
    employee,
    security_context
):

    conn, _ = db
    sid, _ = employee

    for _ in range(5):

        protection.register_failed_attempt(
            conn, sid
        )

    with pytest.raises(AccountLockedError):

        protection.ensure_account_unlocked(
            conn, sid
        )


def test_success_resets_failures(
    db,
    employee,
    security_context
):

    conn, _ = db
    sid, _ = employee

    for _ in range(3):

        protection.register_failed_attempt(
            conn, sid
        )

    protection.register_successful_login(
        conn, sid
    )

    assert protection.get_failed_attempts(
        conn, sid
    ) == 0

    assert audit_repository.get_last_login(
        conn, sid
    ) is not None


def test_administrative_unlock(
    db,
    employee,
    security_context
):

    conn, _ = db
    sid, _ = employee

    for _ in range(5):

        protection.register_failed_attempt(
            conn, sid
        )

    # Synthetic actor for repository-level testing.
    # Administrator authorization is tested separately
    # in the staff service.

    assert protection.unlock_account(
        conn,
        actor_id=sid,
        staff_id=sid
    ) is True

    assert not protection.is_account_locked(
        conn, sid
    )


def test_lock_preserves_active_status(
    db,
    employee,
    security_context
):

    conn, _ = db
    sid, _ = employee

    for _ in range(5):

        protection.register_failed_attempt(
            conn, sid
        )

    identity = staff_repository.find_identity(
        conn, sid
    )

    assert identity.is_active is True

    assert protection.is_account_locked(
        conn, sid
    )


def test_unknown_username(
    db,
    security_context
):

    conn, _ = db

    assert protection.register_failed_attempt(
        conn,
        None
    ) is False
