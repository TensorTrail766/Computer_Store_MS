
from __future__ import annotations

from datetime import date
from decimal import Decimal

from application.exceptions import (
    ValidationError,
    ConflictError,
    NotFoundError,
    AuthorizationError
)

from application.repositories import transaction

from application.repositories.queries import (
    staff_repository
)

from application.services.auth_service import (
    authorize_actor
)

from application.security.permissions import (
    Role,
    Action
)

from application.security.password import hash_password

from application.security import login_protection



MAX_SALARY = Decimal("99999999999999999.99")



def _validate_id(value: int) -> int:

    if type(value) is not int or value <= 0:
        raise ValidationError("Invalid record ID.")

    return value


def _validate_text(
    value: str | None,
    field_name: str,
    max_length: int,
    required: bool = False
) -> str | None:

    if value is None:

        if required:
            raise ValidationError(
                f"{field_name} is required."
            )

        return None

    if not isinstance(value, str):
        raise ValidationError(
            f"Invalid {field_name.lower()}."
        )

    value = value.strip()

    if not value:

        if required:
            raise ValidationError(
                f"{field_name} is required."
            )

        return None

    if len(value) > max_length:
        raise ValidationError(
            f"{field_name} cannot exceed "
            f"{max_length} characters."
        )

    return value


def _validate_role(role: str) -> str:

    try:
        return Role(role).value

    except (ValueError, TypeError):
        raise ValidationError(
            "Invalid staff role."
        ) from None


def _validate_status(is_active: bool) -> bool:

    if type(is_active) is not bool:
        raise ValidationError(
            "Invalid staff status."
        )

    return is_active


def _validate_salary(
    salary: Decimal | None
) -> Decimal | None:

    if salary is None:
        return None

    if not isinstance(salary, Decimal):
        raise ValidationError(
            "Salary must be a Decimal value."
        )

    if not salary.is_finite():
        raise ValidationError("Invalid salary.")

    if salary < 0 or salary > MAX_SALARY:
        raise ValidationError(
            "Salary is outside the permitted range."
        )

    if salary.as_tuple().exponent < -2:
        raise ValidationError(
            "Salary cannot have more than "
            "two decimal places."
        )

    return salary


def _validate_hire_date(
    hire_date: date
) -> date:

    if type(hire_date) is not date:
        raise ValidationError(
            "Invalid hire date."
        )

    return hire_date


def _validate_profile(
    *,
    full_name: str,
    hire_date: date,
    phone: str | None,
    address: str | None,
    position: str | None,
    salary: Decimal | None
) -> dict:

    return {
        "full_name": _validate_text(
            full_name, "Full name", 200, True
        ),
        "hire_date": _validate_hire_date(
            hire_date
        ),
        "phone": _validate_text(
            phone, "Phone", 40
        ),
        "address": _validate_text(
            address, "Address", 400
        ),
        "position": _validate_text(
            position, "Position", 100
        ),
        "salary": _validate_salary(salary)
    }


def _prepare_credentials(
    username: str | None,
    password: str | None
) -> tuple[str | None, str | None]:

    username = _validate_text(
        username,
        "Username",
        80
    )

    if username is None and password is None:
        return None, None

    if username is None or password is None:
        raise ValidationError(
            "Username and password must "
            "be provided together."
        )

    return username, hash_password(password)


def _authorize_admin(
    connection,
    actor_id: int,
    action: Action = Action.MANAGE_STAFF
):

    _validate_id(actor_id)

    staff_repository.find_by_id_for_update(
        connection,
        actor_id
    )

    return authorize_actor(
        connection,
        actor_id,
        action
    )


def _authorize_target(
    connection,
    actor_id: int,
    staff_id: int,
    action: Action = Action.MANAGE_STAFF
) -> dict:

    _validate_id(actor_id)
    _validate_id(staff_id)

    # Consistent lock order reduces deadlock risks
    # between staff management operations.

    records = {}

    for current_id in sorted({actor_id, staff_id}):

        records[current_id] = (
            staff_repository.find_by_id_for_update(
                connection,
                current_id
            )
        )

    authorize_actor(
        connection,
        actor_id,
        action
    )

    target = records[staff_id]

    if target is None:
        raise NotFoundError(
            "Staff member not found."
        )

    return target


def _ensure_updated(affected_rows: int) -> None:

    if affected_rows != 1:
        raise ConflictError(
            "Staff record could not be updated."
        )


def _ensure_unique_username(
    connection,
    username: str | None,
    exclude_staff_id: int | None = None
) -> None:

    if username is None:
        return

    if staff_repository.username_exists(
        connection,
        username,
        exclude_staff_id
    ):
        raise ConflictError(
            "Username is already in use."
        )



def get_staff(
    actor_id: int,
    staff_id: int
) -> dict:

    _validate_id(staff_id)

    with transaction() as connection:

        authorize_actor(
            connection,
            actor_id,
            Action.MANAGE_STAFF
        )

        staff = staff_repository.find_by_id(
            connection,
            staff_id
        )

        if staff is None:
            raise NotFoundError(
                "Staff member not found."
            )

        return staff


def list_staff(
    actor_id: int,
    *,
    search: str | None = None,
    role: str | None = None,
    is_active: bool | None = None,
    offset: int = 0,
    limit: int = 50
) -> list[dict]:

    search = _validate_text(
        search,
        "Search",
        200
    )

    if role is not None:
        role = _validate_role(role)

    if is_active is not None:
        is_active = _validate_status(
            is_active
        )

    with transaction() as connection:

        authorize_actor(
            connection,
            actor_id,
            Action.MANAGE_STAFF
        )

        return staff_repository.find_all(
            connection,
            search=search,
            role=role,
            is_active=is_active,
            offset=offset,
            limit=limit
        )




def create_staff(
    actor_id: int,
    *,
    full_name: str,
    hire_date: date,
    role: str,
    is_active: bool = True,
    phone: str | None = None,
    address: str | None = None,
    position: str | None = None,
    salary: Decimal | None = None,
    username: str | None = None,
    password: str | None = None
) -> int:

    profile = _validate_profile(
        full_name=full_name,
        hire_date=hire_date,
        phone=phone,
        address=address,
        position=position,
        salary=salary
    )

    role = _validate_role(role)

    is_active = _validate_status(is_active)

    username, password_hash = (
        _prepare_credentials(username, password)
    )

    with transaction() as connection:

        _authorize_admin(
            connection,
            actor_id
        )

        _ensure_unique_username(
            connection,
            username
        )

        return staff_repository.create_staff(
            connection,
            **profile,
            role=role,
            is_active=is_active,
            username=username,
            password_hash=password_hash
        )




def update_staff(
    actor_id: int,
    staff_id: int,
    *,
    full_name: str,
    hire_date: date,
    phone: str | None = None,
    address: str | None = None,
    position: str | None = None,
    salary: Decimal | None = None
) -> None:

    profile = _validate_profile(
        full_name=full_name,
        hire_date=hire_date,
        phone=phone,
        address=address,
        position=position,
        salary=salary
    )

    with transaction() as connection:

        _authorize_target(
            connection,
            actor_id,
            staff_id
        )

        affected = staff_repository.update_staff(
            connection,
            staff_id,
            **profile
        )

        _ensure_updated(affected)


def change_staff_status(
    actor_id: int,
    staff_id: int,
    is_active: bool
) -> None:

    is_active = _validate_status(is_active)

    with transaction() as connection:

        _authorize_target(
            connection,
            actor_id,
            staff_id
        )

        if actor_id == staff_id and not is_active:
            raise ConflictError(
                "You cannot deactivate "
                "your own account."
            )

        affected = staff_repository.update_status(
            connection,
            staff_id,
            is_active
        )

        _ensure_updated(affected)




def change_staff_role(
    actor_id: int,
    staff_id: int,
    role: str
) -> None:

    role = _validate_role(role)

    with transaction() as connection:

        _authorize_target(
            connection,
            actor_id,
            staff_id
        )

        if (
            actor_id == staff_id
            and role != Role.ADMIN.value
        ):
            raise ConflictError(
                "You cannot remove your "
                "own administrator role."
            )

        affected = staff_repository.update_role(
            connection,
            staff_id,
            role
        )

        _ensure_updated(affected)




def set_staff_credentials(
    actor_id: int,
    staff_id: int,
    username: str | None,
    password: str | None
) -> None:

    username, password_hash = (
        _prepare_credentials(username, password)
    )

    with transaction() as connection:

        staff = _authorize_target(
            connection,
            actor_id,
            staff_id,
            Action.RESET_USER_PASSWORD
        )

        if staff["role"] == Role.ADMIN.value:
            raise AuthorizationError(
                "Administrator credentials cannot "
                "be changed through this operation."
            )

        _ensure_unique_username(
            connection,
            username,
            exclude_staff_id=staff_id
        )

        affected = (
            staff_repository.update_credentials(
                connection,
                staff_id,
                username,
                password_hash
            )
        )

        _ensure_updated(affected)

        login_protection.unlock_account(
            connection,
            actor_id,
            staff_id
        )



def reset_staff_password(
    actor_id: int,
    staff_id: int,
    new_password: str
) -> None:

    password_hash = hash_password(
        new_password
    )

    with transaction() as connection:

        staff = _authorize_target(
            connection,
            actor_id,
            staff_id,
            Action.RESET_USER_PASSWORD
        )

        if staff["role"] == Role.ADMIN.value:
            raise AuthorizationError(
                "Use the administrator recovery "
                "procedure to reset this password."
            )

        if not staff["username"]:
            raise ValidationError(
                "This employee has no "
                "login credentials."
            )

        affected = staff_repository.update_password(
            connection,
            staff_id,
            password_hash
        )

        _ensure_updated(affected)

        login_protection.unlock_account(
            connection,
            actor_id,
            staff_id
        )




def unlock_staff_account(
    actor_id: int,
    staff_id: int
) -> bool:

    with transaction() as connection:

        _authorize_target(
            connection,
            actor_id,
            staff_id,
            Action.UNLOCK_USER_ACCOUNT
        )

        return login_protection.unlock_account(
            connection,
            actor_id,
            staff_id
        )




def link_employee_party(
    actor_id: int,
    staff_id: int,
    party_id: int | None
) -> None:

    if party_id is not None:
        _validate_id(party_id)

    with transaction() as connection:

        _authorize_target(
            connection,
            actor_id,
            staff_id,
            Action.LINK_EMPLOYEE_PARTY
        )

        affected = (
            staff_repository.link_employee_party(
                connection,
                staff_id,
                party_id
            )
        )

        _ensure_updated(affected)
