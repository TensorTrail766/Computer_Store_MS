
from enum import Enum

from application.exceptions import AuthorizationError


class Role(str, Enum):
    ADMIN = "ADMIN"
    MANAGER = "MANAGER"
    SALES = "SALES"


class Action(str, Enum):
    MANAGE_STAFF = "manage_staff"
    MANAGE_SALES = "manage_sales"
    MANAGE_PURCHASES = "manage_purchases"
    MANAGE_CATALOG = "manage_catalog"
    MANAGE_INVENTORY = "manage_inventory"
    MANAGE_CUSTOMERS = "manage_customers"
    MANAGE_SUPPLIERS = "manage_suppliers"
    COLLECT_CUSTOMER_PAYMENT = "collect_customer_payment"
    MANAGE_ACCOUNTS = "manage_accounts"
    MANAGE_LOANS = "manage_loans"
    TRANSFER_FUNDS = "transfer_funds"
    POST_RETURN = "post_return"
    MANAGE_EXPENSES = "manage_expenses"
    VIEW_REPORTS = "view_reports"
    ENTER_RECONCILIATION = "enter_reconciliation"
    APPROVE_ADJUSTMENT = "approve_adjustment"
    REVERSE_TRANSACTION = "reverse_transaction"
    HARD_DELETE = "hard_delete"
    RESTORE_RECORD = "restore_record"
    MANAGE_BACKUPS = "manage_backups"
    MANAGE_SALARIES = "manage_salaries"
    VIEW_SALARIES = "view_salaries"
    PAY_SALARY = "pay_salary"
    OFFSET_SALARY = "offset_salary"
    LINK_EMPLOYEE_PARTY = "link_employee_party"
    VIEW_AUDIT = "view_audit"
    RESET_USER_PASSWORD = "reset_user_password"
    UNLOCK_USER_ACCOUNT = "unlock_user_account"


ALL_STAFF = frozenset({
    Role.ADMIN, Role.MANAGER, Role.SALES
})

MANAGEMENT = frozenset({
    Role.ADMIN, Role.MANAGER
})

ADMIN_ONLY = frozenset({Role.ADMIN})


PERMISSIONS = {
    Action.MANAGE_STAFF: ADMIN_ONLY,
    Action.MANAGE_SALES: ALL_STAFF,
    Action.MANAGE_PURCHASES: MANAGEMENT,
    Action.MANAGE_CATALOG: MANAGEMENT,
    Action.MANAGE_INVENTORY: MANAGEMENT,
    Action.MANAGE_CUSTOMERS: ALL_STAFF,
    Action.MANAGE_SUPPLIERS: MANAGEMENT,
    Action.COLLECT_CUSTOMER_PAYMENT: ALL_STAFF,
    Action.MANAGE_ACCOUNTS: MANAGEMENT,
    Action.MANAGE_LOANS: MANAGEMENT,
    Action.TRANSFER_FUNDS: MANAGEMENT,
    Action.POST_RETURN: MANAGEMENT,
    Action.MANAGE_EXPENSES: MANAGEMENT,
    Action.VIEW_REPORTS: MANAGEMENT,
    Action.ENTER_RECONCILIATION: MANAGEMENT,
    Action.APPROVE_ADJUSTMENT: ADMIN_ONLY,
    Action.REVERSE_TRANSACTION: ADMIN_ONLY,
    Action.HARD_DELETE: ADMIN_ONLY,
    Action.RESTORE_RECORD: ADMIN_ONLY,
    Action.MANAGE_BACKUPS: ADMIN_ONLY,
    Action.MANAGE_SALARIES: ADMIN_ONLY,
    Action.VIEW_SALARIES: MANAGEMENT,
    Action.PAY_SALARY: MANAGEMENT,
    Action.OFFSET_SALARY: MANAGEMENT,
    Action.LINK_EMPLOYEE_PARTY: ADMIN_ONLY,
    Action.VIEW_AUDIT: ADMIN_ONLY,
    Action.RESET_USER_PASSWORD: ADMIN_ONLY,
    Action.UNLOCK_USER_ACCOUNT: ADMIN_ONLY,
}


def has_permission(role: str, action: Action) -> bool:
    try:
        current_role = Role(role)
    except (ValueError, TypeError):
        return False

    return current_role in PERMISSIONS.get(
        action, frozenset()
    )


def require_permission(role: str, action: Action) -> None:
    if not has_permission(role, action):
        raise AuthorizationError()
