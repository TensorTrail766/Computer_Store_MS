
from dataclasses import dataclass, field
from application.exceptions import (
    DatabaseError,
    ConflictError
)


@dataclass(frozen=True)
class AuthenticatedUser:
    staff_id: int
    full_name: str
    username: str
    role: str


@dataclass(frozen=True)
class StaffCredentials:
    staff_id: int
    full_name: str
    username: str
    password_hash: str | None = field(repr=False)
    role: str
    is_active: bool


@dataclass(frozen=True)
class StaffIdentity:
    staff_id: int
    full_name: str
    username: str | None
    role: str
    is_active: bool
    login_enabled: bool
