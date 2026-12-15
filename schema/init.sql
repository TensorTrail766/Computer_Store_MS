whenever sqlerror exit failure rollback
set define off
set serveroutput on
set sqlblanklines on
prompt init
@@00_v1_preflight.sql
@@01_tables.sql
@@02_constraints.sql
@@04_functions.sql
@@03_views.sql
@@05_procedures.sql
@@06_triggers.sql
@@verify.sql
@@07_jobs.sql
