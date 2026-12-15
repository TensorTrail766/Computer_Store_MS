-- V1.0 candidate upgrade: ONLY disposable copied schema, not production.
whenever sqlerror exit failure rollback
set serveroutput on
set define off
@@00_check.sql
@@00_v1_preflight.sql
@@03_views.sql
@@05_procedures.sql
@@06_triggers.sql
@@verify.sql
-- Old scheduler registrations must be reviewed separately by DBA.
