# Staff repository — integration and defense guide

Status: provisional, schema-reviewed, not merged. The supplied SRS 2.3, DDD 1.3 and SDD 1.0 and uploaded SQL scripts are the baseline. Actual Python handlers, contracts, connection, exceptions, security and services are unavailable; no existing shared file is changed. The handler signatures are taken from the task, not inspected. This guide is a proposal for the group leader to approve, not a verified existing interface.

## Shared assumptions to confirm

- Connection is an existing python-oracledb Connection, autocommit disabled. Handler fetch_one returns a mapping or None, fetch_all returns mappings, fetch_scalar returns scalar, execute returns affected-row count. Case of mapping keys is normalized. ID columns must be fetched as integers (never float). Confirm handler does not commit, roll back, hide errors, or use another connection; SELECT FOR UPDATE must retain the lock.
- Proposed StaffCredentials keyword fields: staff_id, username, password_hash, role, full_name, is_active. Proposed StaffIdentity: staff_id, full_name, username, role, is_active. Active is bool; role is string. Verify actual DTO names, types, required fields, and whether role is an enum before merge. Staff detail/list currently return explicit dictionaries pending any existing DTO contract. Date values retain driver representation (Oracle DATE typically datetime).
- All signatures, parameter annotations and SQL are in the source. Missing rows return None, empty list or 0 affected rows; duplicate check returns bool. Invalid page limits raise ValueError. Other errors propagate unchanged from handler; raw create fallback propagates driver exceptions; service must roll back and map errors according to existing exceptions.py. Do not catch and silently ignore database errors.
- Audit: current generated STAFF audit trigger emits INSERT, UPDATE, DELETE and excludes password_hash. Dedicated password trigger emits PASSWORD_CHANGED without secret values. DDD specifies CREATE; read both CREATE and INSERT for created_at pending naming reconciliation. LOGIN_SUCCESS must be recorded by existing authentication audit workflow; no trigger generates it on a SELECT. FCSMS_AUDIT.log_change uses FCSMS_POSTING.actor_id(); actor context must be established/cleared by the existing service/connection mechanism, including on pooled reuse. Repository never sets actor or edits audit history.
- create_staff uses one raw cursor for RETURNING INTO only. Confirm if handler already supports output binds; if not, propose extracting this exact pattern to a new handler helper execute_returning_id(connection, sql, params, *, out_name='staff_id_out') -> int with existing error conventions. Do not change execute signature or shared code before approval. Cursor var(int), bind output, execute, getvalue()[0], close cursor; no commit. No need to change handler for salary precision: explicit SQL TO_CHAR with fixed decimal separator preserves NUMBER(19,2), then Decimal. If handler already returns Decimal exactly, simplify this projection after verification.
- Username equality follows database uniqueness, no case normalization invented. Profile update is full replacement (nullable inputs explicitly clear values); username editing or enabling credentials for a non-login employee requires atomic username/hash update if service supports it. No new function added without confirmation. Do not call update_password on username-null staff. No authorization, password hashing, session logic or temporary lockout in this module.
- Pagination proposal: offset >= 0, limit 1–100, default 50, stable staff_id order, optional literal case-insensitive substring search on full_name/username, exact role/status filters. No total count until service contract confirms need.

## Function contracts and defense questions

Every function accepts the caller connection first, uses bound data, does not commit or roll back, and is subject to the shared error behavior above. All writes require service authorization (ADMIN for staff management, FR-01.1 and FR-19); no raw errors or hashes may reach browser/logs. Service method names below are conceptual responsibilities, not verified Python symbols. SQL references are exact in staff_repository.py.

| Function and signature (after connection) | Purpose, return and SQL/binds | Constraints/security/dependency and service use | Teacher question / answer |
|---|---|---|---|
| find_credentials(username: str) -> StaffCredentials or None | SELECT six credential fields WHERE username=:username; fetch_one | UNIQUE username and pair check FC_STAFF_139; only auth service credential verification, includes inactive staff; FR-01 | Why not filter active? To let service apply explicit deactivation notice after appropriate credential verification. |
| find_identity(staff_id: int) -> StaffIdentity or None | SELECT identity, role/status WHERE staff_id=:staff_id; fetch_one | PK, role/status checks; protected request identity reload in auth/security; FR-01 | Why reload? Sessions can become stale after role/deactivation changes. |
| find_by_id(staff_id: int) -> dict or None | Explicit detail projection, correlated audit MIN/MAX, bound ID; fetch_one | PK; salary exact Decimal; password_hash never returned; staff details FR-01/17/19 | Why derive timestamps? They are audit events, not STAFF columns. |
| find_all(*, search=None, role=None, is_active=None, offset=0, limit=50) -> list[dict] | Fixed optional predicates, bound filter and pagination values; fetch_all | Role/status domains; bounded list with deterministic order; ADMIN staff register FR-01/19/20 | Why bind search instead of SQL concatenation? Prevent SQL injection; only fixed predicates are assembled. |
| username_exists(username: str, exclude_staff_id: int or None=None) -> bool | COUNT(1) by exact username, optional staff ID exclusion; fetch_scalar | FC_STAFF_001 uniqueness; staff create/edit precheck FR-01 | Does precheck prevent races? No, UNIQUE constraint is final authority. |
| create_staff(*, full_name, hire_date, role, is_active, phone=None, address=None, position=None, salary=None, username=None, password_hash=None) -> int | INSERT ten explicit fields, RETURNING staff_id INTO output bind; raw cursor fallback | identity, NOT NULL, role/status, nonnegative salary and paired credentials; staff creation FR-01/19 | Why RETURNING rather than MAX(id)? It returns the exact inserted ID under concurrency. |
| update_staff(staff_id, *, full_name, hire_date, phone, address, position, salary) -> int | UPDATE six profile fields WHERE staff_id bind; execute | salary check and mandatory fields, no role/credential/party changes; staff edit FR-01/17/19 | Why exclude role? Separate sensitive command enables service authorization and clear audit. |
| update_password(staff_id: int, password_hash: str) -> int | UPDATE password_hash with two binds; execute | pair check, dedicated password audit trigger, hash only; auth/staff password workflow FR-01 | Why no hashing here? The security/service layer owns hashing and verification. |
| update_status(staff_id: int, is_active: bool) -> int | UPDATE is_active with ID and numeric flag; execute | FC_STAFF_003; administrative deactivate/reactivate only FR-01/19 | Why not use status for failed login lock? Administrative status is durable; rate limiting is separate. |
| update_role(staff_id: int, role: str) -> int | UPDATE role using ID/role binds; execute | FC_STAFF_002; staff role management FR-01 | Who decides permissions? Services check actor and business policy; DB validates domain. |
| find_by_id_for_update(staff_id: int) -> dict or None | SELECT explicit columns FOR UPDATE OF staff_id, then detail read; fetch_one | PK lock until transaction ends; service concurrency checks FR-01/17 and NFR-03/04 | Does cursor close release lock? No, transaction completion does. |
| link_employee_party(staff_id: int, party_id: int or None) -> int | UPDATE party_id with both binds; execute | unique FK, CUSTOMER-only trigger, no change after SALARY_OFFSET use; ADMIN identity linkage FR-17.7 | Why not merge STAFF and PARTIES? Employee login and customer financial identity are separate entities. |

Parameter types not expanded in table: full_name/role are str; hire_date is datetime.date; salary is Decimal or None; phone/address/position/username/password_hash optional str where declared; is_active bool; IDs int. Refer to Python annotations for required/default values. No plaintext accepted by interface; service must ensure passed strings are actual encoded hashes. No hash format invented in repository.

## Testing

Run from project root after copying the two Python files and confirming DTO/handler contracts. Use a dedicated disposable Oracle 19c schema with init.sql already applied and verify.sql inspected. No production credentials. The integration test suite creates unique fixture names and never commits. Oracle identity sequences may consume IDs even after rollback. Credentials fixtures are synthetic opaque strings, not real credentials. The test opt-in is a guard, not proof of database isolation; operator must verify DSN/schema independently. Disable any external logging of binds containing hashes.

```bash
export FCSMS_TEST_ISOLATED=YES
export FCSMS_TEST_USER=FCSMS_TEST
export FCSMS_TEST_DSN='localhost:1521/ORCLPDB1'
# Set FCSMS_TEST_PASSWORD securely in the environment.
python -m pytest -q tests/test_db/test_staff_repository.py
```

Expected after integration: 7 passed; no persisted fixture rows or audit events. Without opt-in: 7 skipped. Tests cover all requested basic operations; further two-session row-lock contention, party rejection/offset immutability, actor context and sanitized exception/logging tests should be added with real service fixtures. Actual local execution is documented separately; no Oracle connection or current handler/DTO code is available here.

## Release gates

1. Review handler, contracts, exceptions, services, connection and tests in actual branch.
2. Approve or adjust DTO fields, list and write return types, password/username edit contract, actor handling and handler OUT-bind approach.
3. Run existing handler tests plus repository suite against isolated Oracle. Check audit actor/event types, decimal precision, constraint exceptions and rollback. Verify no password hash in audit or error logs.
4. Verify runtime grants for STAFF reads/writes and AUDIT_LOG reads, and trigger validity. No schema changes proposed.
5. Commit only after successful review and test evidence.

Suggested commit: `feat(repository): implement staff database access and tests`
