
from __future__ import annotations

from datetime import datetime

from oracledb import Connection

from application.exceptions import ValidationError

from application.handlers.database_handler import (
    execute_returning_id,
    fetch_scalar
)



def _record_security_event(
    connection: Connection,
    *,
    actor_id: int | None,
    staff_id: int | None,
    action_type: str,
    description: str
) -> int:
    """Insert an immutable security audit event."""

    sql = """
        INSERT INTO audit_log (
            staff_id,
            action_type,
            table_name,
            record_id,
            action_date,
            description
        )
        VALUES (
            :actor_id,
            :action_type,
            'STAFF',
            :record_id,
            SYS_EXTRACT_UTC(SYSTIMESTAMP),
            TO_CLOB(:description)
        )
        RETURNING audit_id INTO :audit_id_out
    """

    params = {
        "actor_id": actor_id,
        "action_type": action_type,
        "record_id": staff_id,
        "description": description
    }

    return execute_returning_id(
        connection,
        sql,
        params,
        "audit_id_out"
    )


# ==========================================================
# LOGIN EVENTS
# ==========================================================

def record_login_success(
    connection: Connection,
    staff_id: int
) -> int:
    """Record a successful login."""

    return _record_security_event(
        connection,
        actor_id=staff_id,
        staff_id=staff_id,
        action_type="LOGIN_SUCCESS",
        description="Successful authentication."
    )


def record_login_failure(
    connection: Connection,
    staff_id: int | None = None
) -> int:
    """Record an unsuccessful login attempt."""

    return _record_security_event(
        connection,
        actor_id=None,
        staff_id=staff_id,
        action_type="LOGIN_FAILED",
        description="Unsuccessful authentication."
    )


def record_login_blocked(
    connection: Connection,
    staff_id: int | None = None
) -> int:
    """Record a login attempt blocked by throttling."""

    return _record_security_event(
        connection,
        actor_id=None,
        staff_id=staff_id,
        action_type="LOGIN_BLOCKED",
        description="Login attempt temporarily blocked."
    )


def record_account_locked(
    connection: Connection,
    staff_id: int
) -> int:
    """Record an automatic temporary account lock."""

    return _record_security_event(
        connection,
        actor_id=None,
        staff_id=staff_id,
        action_type="ACCOUNT_LOCKED",
        description="Temporary authentication lock applied."
    )


def record_account_unlocked(
    connection: Connection,
    actor_id: int,
    staff_id: int
) -> int:
    """Record administrative account unlocking."""

    return _record_security_event(
        connection,
        actor_id=actor_id,
        staff_id=staff_id,
        action_type="ACCOUNT_UNLOCKED",
        description="Temporary authentication lock cleared."
    )



def record_logout(
    connection: Connection,
    staff_id: int
) -> int:
    """Record a user logout."""

    return _record_security_event(
        connection,
        actor_id=staff_id,
        staff_id=staff_id,
        action_type="LOGOUT",
        description="User logged out."
    )



def get_last_login(
    connection: Connection,
    staff_id: int
) -> datetime | None:
    """Retrieve the most recent successful login."""

    return fetch_scalar(
        connection,
        """
        SELECT MAX(action_date)
        FROM audit_log
        WHERE table_name = 'STAFF'
          AND record_id = :staff_id
          AND action_type = 'LOGIN_SUCCESS'
        """,
        {"staff_id": staff_id}
    )


def count_failed_logins(
    connection: Connection,
    staff_id: int,
    window_seconds: int = 900
) -> int:
    """Count recent failed logins after the last reset event."""

    if (
        type(window_seconds) is not int
        or window_seconds <= 0
    ):
        raise ValidationError(
            "Login attempt window must be positive."
        )

    result = fetch_scalar(
        connection,
        """
        SELECT COUNT(*)
        FROM audit_log a
        WHERE a.table_name = 'STAFF'
          AND a.record_id = :staff_id
          AND a.action_type = 'LOGIN_FAILED'
          AND a.action_date >
              SYS_EXTRACT_UTC(SYSTIMESTAMP)
              - NUMTODSINTERVAL(
                    :window_seconds,
                    'SECOND'
                )
          AND NOT EXISTS (
              SELECT 1
              FROM audit_log b
              WHERE b.table_name = 'STAFF'
                AND b.record_id = a.record_id
                AND b.action_type IN (
                    'LOGIN_SUCCESS',
                    'ACCOUNT_UNLOCKED',
                    'ACCOUNT_LOCKED'
                )
                AND (
                    b.action_date > a.action_date
                    OR (
                        b.action_date = a.action_date
                        AND b.audit_id > a.audit_id
                    )
                )
          )
        """,
        {
            "staff_id": staff_id,
            "window_seconds": window_seconds
        }
    )

    return int(result)


def get_latest_security_event(
    connection: Connection,
    staff_id: int,
    action_type: str
) -> datetime | None:
    """Retrieve the latest timestamp for a security event."""

    allowed_events = {
        "LOGIN_SUCCESS",
        "LOGIN_FAILED",
        "LOGIN_BLOCKED",
        "ACCOUNT_LOCKED",
        "ACCOUNT_UNLOCKED",
        "LOGOUT"
    }

    if action_type not in allowed_events:
        raise ValidationError(
            "Invalid security event type."
        )

    return fetch_scalar(
        connection,
        """
        SELECT MAX(action_date)
        FROM audit_log
        WHERE table_name = 'STAFF'
          AND record_id = :staff_id
          AND action_type = :action_type
        """,
        {
            "staff_id": staff_id,
            "action_type": action_type
        }
    )
