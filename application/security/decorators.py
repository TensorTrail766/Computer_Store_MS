
from __future__ import annotations

from functools import wraps

from flask import g

from application.exceptions import AuthorizationError

from application.security.permissions import (
    Role,
    Action,
    require_permission
)

from application.security.session_manager import (
    get_session_user
)


def login_required(view_function):
    """Require a valid authenticated session."""

    @wraps(view_function)
    def wrapper(*args, **kwargs):

        user = get_session_user()

        g.current_user = user

        return view_function(*args, **kwargs)

    return wrapper


def permission_required(action: Action):
    """Require a specific application permission."""

    action = Action(action)

    def decorator(view_function):

        @wraps(view_function)
        def wrapper(*args, **kwargs):

            user = get_session_user()

            require_permission(
                user.role,
                action
            )

            g.current_user = user

            return view_function(*args, **kwargs)

        return wrapper

    return decorator



def role_required(*roles: Role):
    """Restrict access to specified staff roles."""

    if not roles:
        raise ValueError(
            "At least one role must be specified."
        )

    allowed_roles = frozenset(
        Role(role) for role in roles
    )

    def decorator(view_function):

        @wraps(view_function)
        def wrapper(*args, **kwargs):

            user = get_session_user()

            try:
                current_role = Role(user.role)

            except (ValueError, TypeError):
                raise AuthorizationError() from None

            if current_role not in allowed_roles:
                raise AuthorizationError()

            g.current_user = user

            return view_function(*args, **kwargs)

        return wrapper

    return decorator
