-- Read-only checks. Run only as dedicated FCSMS schema owner.
whenever sqlerror exit failure rollback
set serveroutput on
set sqlblanklines on
declare n number; k number;
begin
 if user in ('SYS','SYSTEM') or user<>sys_context('USERENV','CURRENT_SCHEMA') then raise_application_error(-20510,'Dedicated schema owner required'); end if;
 select count(*) into n from user_tables where table_name='PAYMENTS';
 if n=1 then
  execute immediate q'[select count(*) from payments where event_kind='SALARY_OFFSET' or salary_id is not null]' into k;
  if k>0 then raise_application_error(-20511,'Existing salary-offset history: migration required; do not install this candidate'); end if;
  execute immediate q'[select count(*) from payments p join financial_account a on a.account_id=p.account_id join financial_account b on b.account_id=p.counterparty_account_id where a.cur_code<>b.cur_code]' into k;
  if k>0 then raise_application_error(-20515,'Existing cross-currency payment history requires migration'); end if;
  execute immediate q'[select count(*) from (select p.event_group from payments p join financial_account a on a.account_id=p.account_id where p.event_kind='TRANSFER' group by p.event_group having count(distinct a.cur_code)>1)]' into k;
  if k>0 then raise_application_error(-20516,'Existing cross-currency transfers require migration'); end if;
 end if;
 select count(*) into n from user_tables where table_name='STAFF';
 if n=1 then
  execute immediate 'select count(*) from staff where party_id is not null' into k;
  if k>0 then raise_application_error(-20512,'Existing employee-party links: review migration'); end if;
 end if;
 select count(*) into n from user_tables where table_name='CATEGORIES';
 if n=1 then
  execute immediate 'select count(*) from categories c join categories p on p.category_id=c.parent_category_id where p.parent_category_id is not null' into k;
  if k>0 then raise_application_error(-20513,'Existing categories exceed two levels: review migration'); end if;
 end if;
 select count(*) into n from user_scheduler_jobs where job_name='FC_MONTH_END' and enabled='TRUE';
 if n>0 then raise_application_error(-20514,'Disable legacy month-end job with DBA before installing'); end if;
 dbms_output.put_line('PASS: V1.0 preflight');
end;
/
