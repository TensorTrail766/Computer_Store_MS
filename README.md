# Forqani Computer Store Management System (FCSMS)

![Python](https://img.shields.io/badge/Python-Backend-3776AB?logo=python&logoColor=white)
![Flask](https://img.shields.io/badge/Flask-Web_Framework-000000?logo=flask)
![Oracle](https://img.shields.io/badge/Oracle-Database-F80000?logo=oracle)
![Version](https://img.shields.io/badge/Version-1.0-blue)
![Status](https://img.shields.io/badge/Status-In_Development-yellow)

## Project baseline

FCSMS is a single-store management system for staff, catalog, inventory, purchasing, sales, returns, financial accounts, expenses, monthly salaries, reporting, audit, and recovery. The authoritative V1.0 requirements and data-design baselines are in [docs/FCSMS_SRS_v1.0.docx](docs/FCSMS_SRS_v1.0.docx) and [docs/FCSMS_DDD_v1.0.docx](docs/FCSMS_DDD_v1.0.docx). The SDD must be reconciled with those documents before it is treated as authoritative; in particular, its salary-offset material is not part of the V1.0 baseline.

The system uses Python, Flask, Jinja2, HTML/CSS, Oracle 19c, SQL, and PL/SQL. The application follows a layered structure: presentation, routes, services, repositories, and database.

## V1.0 scope summary

- **Roles:** ADMIN, MANAGER, SALES. Permissions are enforced server-side; there is no separate inventory-staff role.
- **Catalog and inventory:** Products, brands, root categories with one subcategory level, receipt batches, FIFO stock, and defective-stock movements. Stock is derived from the movement/batch ledger.
- **Sales and purchases:** Draft/post/cancel lifecycle, invoice and supplier-bill references, source-linked payments, and immutable posted history with compensating reversals.
- **Services and repairs:** Service/repair labor uses non-stock `SKU-SRV-*` / `SKU-REP-*` sale lines. Basic repair notes are stored on the sale; there is no separate repair-ticket table or staged repair lifecycle.
- **Returns:** Source-linked customer/supplier return, refund, exchange, replacement, quarantine, and resolution events.
- **Finance:** Native-currency accounts, AFN reporting snapshots, same-currency transfers/settlements, loans through account events, and manual cash reconciliation. Cross-currency transfers are out of scope.
- **Salaries:** User-created monthly salary obligations and linked expense-only disbursements. Employee salary offsets and employee-to-customer linkage are excluded.
- **Data model:** 19 physical tables and 8 read-only views. No separate `REPAIRS`, `LOANS`, `CURRENCIES`, exchange-rate-history, report-history, or stored account-balance tables.
- **Business dates:** Authorized historical dates are allowed where specified; future posting is rejected. Event timestamps are stored in UTC and displayed using Asia/Kabul.

See the SRS/DDD for complete rules and role permissions. This summary does not replace those documents.

## Repository structure

```text
.
├── app.py
├── config.py
├── application/
│   ├── handlers/
│   ├── repositories/queries/
│   ├── routes/
│   ├── security/
│   └── services/
├── docs/
│   ├── FCSMS_DDD_v1.0.docx
│   ├── FCSMS_SDD_v1.0.docx
│   └── FCSMS_SRS_v1.0.docx
├── presentation/
│   ├── static/
│   └── templates/
├── schema/
│   ├── 00_v1_preflight.sql
│   ├── 01_tables.sql
│   ├── 02_constraints.sql
│   ├── 03_views.sql
│   ├── 04_functions.sql
│   ├── 05_procedures.sql
│   ├── 06_triggers.sql
│   └── init.sql
├── scripts/
└── tests/
```

The SQL deployment sequence is defined by [schema/init.sql](schema/init.sql). It runs the V1 preflight, tables, constraints, helpers, views, posting package, triggers, and verification. `schema/07_jobs.sql` contains disabled backup schedule placeholders; do not enable them until backup operations and storage integration exist.

## Setup

1. Install Python 3 and Oracle Database 19c connectivity prerequisites.
2. Create and activate a virtual environment.
3. Install dependencies with `pip install -r requirements.txt`.
4. Copy `.env.example` to `.env` and set the Oracle connection values and application secret. Do not commit `.env` or production credentials.
5. Create a dedicated development schema owner. Review the warnings and run `schema/init.sql` using an Oracle SQL*Plus-compatible client against a disposable development schema.
6. Start the Flask development application with `python app.py` only for local development. Use a production WSGI server and HTTPS reverse proxy for deployment.

The schema is a static candidate and has not been certified for production. Run SQL tests and verification against an isolated Oracle database before relying on it.

## Current implementation status

The repository contains the Flask application foundation, authentication/security and staff workflows, Oracle access helpers, SQL schema candidate, and tests for implemented areas. The module route file is currently empty and the full set of required sales, purchase, returns, finance, salary, reporting, administration, backup, and browser workflows is not yet implemented or validated. The DDD verification groups remain pending until execution evidence is recorded. Do not infer completion from a schema object or planned test.

## Verification

Run Python tests from the project virtual environment with `pytest`. Oracle schema and transactional acceptance checks require a dedicated disposable Oracle schema; follow the DDD/SDD test setup and do not run destructive schema tests against production data.

## Project documents

| Document | Purpose |
|---|---|
| [docs/FCSMS_SRS_v1.0.docx](docs/FCSMS_SRS_v1.0.docx) | Functional and non-functional requirements; V1.0 behavior baseline |
| [docs/FCSMS_DDD_v1.0.docx](docs/FCSMS_DDD_v1.0.docx) | Data model, database contracts, constraints, and verification matrix |
| [docs/FCSMS_SDD_v1.0.docx](docs/FCSMS_SDD_v1.0.docx) | Software design and implementation guidance.


---

**Forqani Computer Store Management System — V1.0**