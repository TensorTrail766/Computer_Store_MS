-- FCSMS V1.0 candidate | Oracle 19c | clean development schema only
whenever sqlerror exit failure rollback
set define off
set serveroutput on
set sqlblanklines on
prompt 04_functions
create or replace function fn_convert_to_afn(p_amount number,p_rate number) return number deterministic is
begin
 if p_rate is null or p_rate<=0 then raise_application_error(-20010,'Invalid AFN rate'); end if;
 return round(p_amount*p_rate,2);
end;
/
create or replace function fn_get_warranty_status(p_end_date date,p_as_of date) return varchar2 deterministic is
begin
 if p_as_of is null then raise_application_error(-20011,'Supply as-of date'); end if;
 return case when p_end_date is null then 'NONE' when trunc(p_as_of)<=trunc(p_end_date) then 'ACTIVE' else 'EXPIRED' end;
end;
/

