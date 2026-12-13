whenever sqlerror exit failure rollback
set define off
set serveroutput on
set sqlblanklines on
prompt 07_jobs
-- Requires CREATE JOB. No job is enabled by this script.
declare
 v_start timestamp with time zone;
 procedure register_job(n varchar2,freq varchar2) is k number;
 begin
 select count(*) into k from user_scheduler_jobs where job_name='FC_'||n;
 if k=0 then
 dbms_scheduler.create_job(job_name=>'FC_'||n, job_type=>'PLSQL_BLOCK',
 job_action=>'begin fcsms_ops.'||n||'; end;',
 start_date=>v_start,
 repeat_interval=>freq||case when n='MONTH_END' then ';BYMINUTE=59;BYSECOND=59' else ';BYMINUTE=0;BYSECOND=0' end,enabled=>false,auto_drop=>false);
 end if;
 end;
begin
 select systimestamp at time zone 'Asia/Kabul' into v_start from dual;
 register_job('BACKUP_DAILY','FREQ=DAILY;BYHOUR=1');
 register_job('BACKUP_WEEKLY','FREQ=WEEKLY;BYDAY=FRI;BYHOUR=2');
 register_job('BACKUP_YEARLY','FREQ=YEARLY;BYMONTH=1;BYMONTHDAY=1;BYHOUR=3');
 register_job('MONTH_END','FREQ=MONTHLY;BYMONTHDAY=-1;BYHOUR=23');
end;
/
select job_name,enabled,state from user_scheduler_jobs where job_name in ('FC_BACKUP_DAILY','FC_BACKUP_WEEKLY','FC_BACKUP_YEARLY','FC_MONTH_END');

