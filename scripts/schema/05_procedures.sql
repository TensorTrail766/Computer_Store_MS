whenever sqlerror exit failure rollback
set serveroutput on
set define off
-- 00_check.sql
whenever sqlerror exit failure rollback
set define off
set serveroutput on
set sqlblanklines on
prompt 00_check
select user as connected_owner,sys_context('USERENV','CURRENT_SCHEMA') as current_schema_name from dual;
select table_name,constraint_name,constraint_type,status from user_constraints where constraint_type in ('R','U') order by table_name,constraint_name;
declare
 n number;
 procedure check_col(t varchar2,c varchar2,d varchar2,nu varchar2,pk number) is
 begin
 select count(*) into n from user_tab_columns u where table_name=t and column_name=c and nullable=nu
 and case when data_type='NUMBER' then 'NUMBER('||data_precision||case when data_scale=0 then '' else ','||data_scale end||')'
 when data_type in ('VARCHAR2','CHAR') then data_type||'('||char_length||case when char_used='C' and data_type='VARCHAR2' then ' CHAR' end||')'
 else data_type end=d
 and (pk=0 or (identity_column='YES' and exists(select 1 from user_constraints k join user_cons_columns a on k.constraint_name=a.constraint_name where k.table_name=t and k.constraint_type='P' and k.status='ENABLED' and a.column_name=c and not exists(select 1 from user_cons_columns b where b.constraint_name=k.constraint_name and b.position>1))));
 if n<>1 then raise_application_error(-20001,'Inspect '||t||'.'||c||' expected '||d||' nullable='||nu||' PK='||pk); end if;
 end;
begin
 if user<>sys_context('USERENV','CURRENT_SCHEMA') or user in ('SYS','SYSTEM') then raise_application_error(-20003,'Connect as the dedicated FCSMS owner');end if;
 select count(*) into n from user_tables where table_name='STAFF';
 if n=1 then
 select count(*) into n from user_tab_columns where table_name='STAFF';
 if n<>12 then raise_application_error(-20002,'Column count mismatch STAFF'); end if;
 check_col('STAFF','STAFF_ID','NUMBER(19)','N',1);
 check_col('STAFF','FULL_NAME','VARCHAR2(200 CHAR)','N',0);
 check_col('STAFF','PHONE','VARCHAR2(40 CHAR)','Y',0);
 check_col('STAFF','ADDRESS','VARCHAR2(400 CHAR)','Y',0);
 check_col('STAFF','POSITION','VARCHAR2(100 CHAR)','Y',0);
 check_col('STAFF','SALARY','NUMBER(19,2)','Y',0);
 check_col('STAFF','HIRE_DATE','DATE','N',0);
 check_col('STAFF','USERNAME','VARCHAR2(80 CHAR)','Y',0);
 check_col('STAFF','PASSWORD_HASH','VARCHAR2(512 CHAR)','Y',0);
 check_col('STAFF','ROLE','VARCHAR2(40 CHAR)','N',0);
 check_col('STAFF','IS_ACTIVE','NUMBER(1)','N',0);
 check_col('STAFF','PARTY_ID','NUMBER(19)','Y',0);
 dbms_output.put_line('Compatible STAFF'); else dbms_output.put_line('Missing STAFF'); end if;
 select count(*) into n from user_tables where table_name='PARTIES';
 if n=1 then
 select count(*) into n from user_tab_columns where table_name='PARTIES';
 if n<>7 then raise_application_error(-20002,'Column count mismatch PARTIES'); end if;
 check_col('PARTIES','PARTY_ID','NUMBER(19)','N',1);
 check_col('PARTIES','PARTY_NAME','VARCHAR2(200 CHAR)','N',0);
 check_col('PARTIES','PHONE','VARCHAR2(40 CHAR)','Y',0);
 check_col('PARTIES','EMAIL','VARCHAR2(254 CHAR)','Y',0);
 check_col('PARTIES','ADDRESS','VARCHAR2(400 CHAR)','Y',0);
 check_col('PARTIES','PARTY_TYPE','VARCHAR2(40 CHAR)','N',0);
 check_col('PARTIES','IS_ACTIVE','NUMBER(1)','N',0);
 dbms_output.put_line('Compatible PARTIES'); else dbms_output.put_line('Missing PARTIES'); end if;
 select count(*) into n from user_tables where table_name='BRANDS';
 if n=1 then
 select count(*) into n from user_tab_columns where table_name='BRANDS';
 if n<>3 then raise_application_error(-20002,'Column count mismatch BRANDS'); end if;
 check_col('BRANDS','BRAND_ID','NUMBER(19)','N',1);
 check_col('BRANDS','BRAND_NAME','VARCHAR2(100 CHAR)','N',0);
 check_col('BRANDS','IS_ACTIVE','NUMBER(1)','N',0);
 dbms_output.put_line('Compatible BRANDS'); else dbms_output.put_line('Missing BRANDS'); end if;
 select count(*) into n from user_tables where table_name='CATEGORIES';
 if n=1 then
 select count(*) into n from user_tab_columns where table_name='CATEGORIES';
 if n<>5 then raise_application_error(-20002,'Column count mismatch CATEGORIES'); end if;
 check_col('CATEGORIES','CATEGORY_ID','NUMBER(19)','N',1);
 check_col('CATEGORIES','CATEGORY_NAME','VARCHAR2(100 CHAR)','N',0);
 check_col('CATEGORIES','PARENT_CATEGORY_ID','NUMBER(19)','Y',0);
 check_col('CATEGORIES','DESCRIPTION','CLOB','Y',0);
 check_col('CATEGORIES','IS_ACTIVE','NUMBER(1)','N',0);
 dbms_output.put_line('Compatible CATEGORIES'); else dbms_output.put_line('Missing CATEGORIES'); end if;
 select count(*) into n from user_tables where table_name='PRODUCTS';
 if n=1 then
 select count(*) into n from user_tab_columns where table_name='PRODUCTS';
 if n<>11 then raise_application_error(-20002,'Column count mismatch PRODUCTS'); end if;
 check_col('PRODUCTS','PRODUCT_ID','NUMBER(19)','N',1);
 check_col('PRODUCTS','SKU','VARCHAR2(80 CHAR)','N',0);
 check_col('PRODUCTS','PRODUCT_NAME','VARCHAR2(200 CHAR)','N',0);
 check_col('PRODUCTS','CATEGORY_ID','NUMBER(19)','N',0);
 check_col('PRODUCTS','BRAND_ID','NUMBER(19)','Y',0);
 check_col('PRODUCTS','MODEL','VARCHAR2(100 CHAR)','Y',0);
 check_col('PRODUCTS','SPECIFICATION','VARCHAR2(400)','Y',0);
 check_col('PRODUCTS','UNIT_OF_MEASURE','VARCHAR2(40 CHAR)','N',0);
 check_col('PRODUCTS','SELLING_PRICE_AFN','NUMBER(19,2)','N',0);
 check_col('PRODUCTS','REORDER_LEVEL','NUMBER(10,2)','N',0);
 check_col('PRODUCTS','IS_ACTIVE','NUMBER(1)','N',0);
 dbms_output.put_line('Compatible PRODUCTS'); else dbms_output.put_line('Missing PRODUCTS'); end if;
 select count(*) into n from user_tables where table_name='PURCHASES';
 if n=1 then
 select count(*) into n from user_tab_columns where table_name='PURCHASES';
 if n<>9 then raise_application_error(-20002,'Column count mismatch PURCHASES'); end if;
 check_col('PURCHASES','PURCHASE_ID','NUMBER(19)','N',1);
 check_col('PURCHASES','SUP_BILL_NO','VARCHAR2(80 CHAR)','Y',0);
 check_col('PURCHASES','PARTY_ID','NUMBER(19)','N',0);
 check_col('PURCHASES','CREATED_BY_STAFF_ID','NUMBER(19)','N',0);
 check_col('PURCHASES','PURCHASE_DATE','DATE','N',0);
 check_col('PURCHASES','CUR_CODE','CHAR(3)','N',0);
 check_col('PURCHASES','EXCHANGE_RATE','NUMBER(18,8)','N',0);
 check_col('PURCHASES','DOCUMENT_STATUS','VARCHAR2(40 CHAR)','N',0);
 check_col('PURCHASES','IDEMPOTENCY_KEY','VARCHAR2(100 CHAR)','N',0);
 dbms_output.put_line('Compatible PURCHASES'); else dbms_output.put_line('Missing PURCHASES'); end if;
 select count(*) into n from user_tables where table_name='PURCHASE_ITEMS';
 if n=1 then
 select count(*) into n from user_tab_columns where table_name='PURCHASE_ITEMS';
 if n<>8 then raise_application_error(-20002,'Column count mismatch PURCHASE_ITEMS'); end if;
 check_col('PURCHASE_ITEMS','PURCHASE_ITEM_ID','NUMBER(19)','N',1);
 check_col('PURCHASE_ITEMS','PURCHASE_ID','NUMBER(19)','N',0);
 check_col('PURCHASE_ITEMS','PRODUCT_ID','NUMBER(19)','N',0);
 check_col('PURCHASE_ITEMS','QTY','NUMBER(10,2)','N',0);
 check_col('PURCHASE_ITEMS','UNIT_COST','NUMBER(19,2)','N',0);
 check_col('PURCHASE_ITEMS','SUPPLIER_WARRANTY_DURATION','NUMBER(5)','Y',0);
 check_col('PURCHASE_ITEMS','SUPPLIER_WARRANTY_UNIT','VARCHAR2(10 CHAR)','Y',0);
 check_col('PURCHASE_ITEMS','UNIT_OF_MEASURE','VARCHAR2(50 CHAR)','N',0);
 dbms_output.put_line('Compatible PURCHASE_ITEMS'); else dbms_output.put_line('Missing PURCHASE_ITEMS'); end if;
 select count(*) into n from user_tables where table_name='PRODUCT_BATCH';
 if n=1 then
 select count(*) into n from user_tab_columns where table_name='PRODUCT_BATCH';
 if n<>7 then raise_application_error(-20002,'Column count mismatch PRODUCT_BATCH'); end if;
 check_col('PRODUCT_BATCH','BATCH_ID','NUMBER(19)','N',1);
 check_col('PRODUCT_BATCH','PRODUCT_ID','NUMBER(19)','N',0);
 check_col('PRODUCT_BATCH','IS_OPENING_STOCK','NUMBER(1)','N',0);
 check_col('PRODUCT_BATCH','INIT_QTY','NUMBER(10,2)','N',0);
 check_col('PRODUCT_BATCH','REMAINING_QTY','NUMBER(10,2)','N',0);
 check_col('PRODUCT_BATCH','UNIT_COST_AFN','NUMBER(19,2)','N',0);
 check_col('PRODUCT_BATCH','RECEIVED_AT','TIMESTAMP(6)','N',0);
 dbms_output.put_line('Compatible PRODUCT_BATCH'); else dbms_output.put_line('Missing PRODUCT_BATCH'); end if;
 select count(*) into n from user_tables where table_name='SALES';
 if n=1 then
 select count(*) into n from user_tab_columns where table_name='SALES';
 if n<>11 then raise_application_error(-20002,'Column count mismatch SALES'); end if;
 check_col('SALES','SALE_ID','NUMBER(19)','N',1);
 check_col('SALES','INVOICE_NO','VARCHAR2(80 CHAR)','Y',0);
 check_col('SALES','CUSTOMER_ID','NUMBER(19)','Y',0);
 check_col('SALES','CREATED_BY_STAFF_ID','NUMBER(19)','N',0);
 check_col('SALES','SALE_DATE','DATE','N',0);
 check_col('SALES','CUR_CODE','CHAR(3)','N',0);
 check_col('SALES','EXCHANGE_RATE','NUMBER(18,8)','N',0);
 check_col('SALES','DISCOUNT','NUMBER(19,2)','N',0);
 check_col('SALES','INVOICE_NOTE','VARCHAR2(255)','Y',0);
 check_col('SALES','DOCUMENT_STATUS','VARCHAR2(40 CHAR)','N',0);
 check_col('SALES','IDEMPOTENCY_KEY','VARCHAR2(100 CHAR)','N',0);
 dbms_output.put_line('Compatible SALES'); else dbms_output.put_line('Missing SALES'); end if;
 select count(*) into n from user_tables where table_name='SALE_ITEMS';
 if n=1 then
 select count(*) into n from user_tab_columns where table_name='SALE_ITEMS';
 if n<>9 then raise_application_error(-20002,'Column count mismatch SALE_ITEMS'); end if;
 check_col('SALE_ITEMS','SALE_ITEM_ID','NUMBER(19)','N',1);
 check_col('SALE_ITEMS','SALE_ID','NUMBER(19)','N',0);
 check_col('SALE_ITEMS','PRODUCT_ID','NUMBER(19)','N',0);
 check_col('SALE_ITEMS','QTY','NUMBER(10,2)','N',0);
 check_col('SALE_ITEMS','UNIT_PRICE','NUMBER(19,2)','N',0);
 check_col('SALE_ITEMS','DISCOUNT','NUMBER(19,2)','N',0);
 check_col('SALE_ITEMS','WARRANTY_DURATION','NUMBER(5)','Y',0);
 check_col('SALE_ITEMS','WARRANTY_UNIT','VARCHAR2(10 CHAR)','Y',0);
 check_col('SALE_ITEMS','SERIAL_NOTE','VARCHAR2(400 CHAR)','Y',0);
 dbms_output.put_line('Compatible SALE_ITEMS'); else dbms_output.put_line('Missing SALE_ITEMS'); end if;
 select count(*) into n from user_tables where table_name='RETURNS';
 if n=1 then
 select count(*) into n from user_tab_columns where table_name='RETURNS';
 if n<>15 then raise_application_error(-20002,'Column count mismatch RETURNS'); end if;
 check_col('RETURNS','RETURN_ID','NUMBER(19)','N',1);
 check_col('RETURNS','PARENT_RETURN_ID','NUMBER(19)','Y',0);
 check_col('RETURNS','RETURN_TYPE','VARCHAR2(40 CHAR)','N',0);
 check_col('RETURNS','RETURN_DIRECTION','VARCHAR2(40 CHAR)','N',0);
 check_col('RETURNS','SALE_ID','NUMBER(19)','Y',0);
 check_col('RETURNS','PARTY_ID','NUMBER(19)','Y',0);
 check_col('RETURNS','PURCHASE_ID','NUMBER(19)','Y',0);
 check_col('RETURNS','STAFF_ID','NUMBER(19)','N',0);
 check_col('RETURNS','RETURN_DATE','DATE','N',0);
 check_col('RETURNS','RESOLUTION_TYPE','VARCHAR2(40 CHAR)','N',0);
 check_col('RETURNS','CUR_CODE','CHAR(3)','N',0);
 check_col('RETURNS','EXCHANGE_RATE','NUMBER(18,8)','N',0);
 check_col('RETURNS','DOCUMENT_STATUS','VARCHAR2(40 CHAR)','N',0);
 check_col('RETURNS','NOTES','CLOB','Y',0);
 check_col('RETURNS','IDEMPOTENCY_KEY','VARCHAR2(100 CHAR)','N',0);
 dbms_output.put_line('Compatible RETURNS'); else dbms_output.put_line('Missing RETURNS'); end if;
 select count(*) into n from user_tables where table_name='RETURN_ITEMS';
 if n=1 then
 select count(*) into n from user_tab_columns where table_name='RETURN_ITEMS';
 if n<>14 then raise_application_error(-20002,'Column count mismatch RETURN_ITEMS'); end if;
 check_col('RETURN_ITEMS','RETURN_ITEM_ID','NUMBER(19)','N',1);
 check_col('RETURN_ITEMS','RETURN_ID','NUMBER(19)','N',0);
 check_col('RETURN_ITEMS','PARENT_RETURN_ITEM_ID','NUMBER(19)','Y',0);
 check_col('RETURN_ITEMS','SALE_ITEM_ID','NUMBER(19)','Y',0);
 check_col('RETURN_ITEMS','PURCHASE_ITEM_ID','NUMBER(19)','Y',0);
 check_col('RETURN_ITEMS','DEFECTIVE_STOCK_ID','NUMBER(19)','Y',0);
 check_col('RETURN_ITEMS','QTY','NUMBER(10,2)','N',0);
 check_col('RETURN_ITEMS','CONDITION_STATUS','VARCHAR2(40 CHAR)','N',0);
 check_col('RETURN_ITEMS','UNIT_VALUE','NUMBER(19,2)','N',0);
 check_col('RETURN_ITEMS','PRODUCT_ID','NUMBER(19)','Y',0);
 check_col('RETURN_ITEMS','REPLACEMENT_WARRANTY_DURATION','NUMBER(5)','Y',0);
 check_col('RETURN_ITEMS','REPLACEMENT_WARRANTY_UNIT','VARCHAR2(10 CHAR)','Y',0);
 check_col('RETURN_ITEMS','WARRANTY_POLICY','VARCHAR2(10 CHAR)','Y',0);
 check_col('RETURN_ITEMS','REASON','VARCHAR2(40 CHAR)','Y',0);
 dbms_output.put_line('Compatible RETURN_ITEMS'); else dbms_output.put_line('Missing RETURN_ITEMS'); end if;
 select count(*) into n from user_tables where table_name='DEFECTIVE_STOCK';
 if n=1 then
 select count(*) into n from user_tab_columns where table_name='DEFECTIVE_STOCK';
 if n<>10 then raise_application_error(-20002,'Column count mismatch DEFECTIVE_STOCK'); end if;
 check_col('DEFECTIVE_STOCK','DEFECTIVE_STOCK_ID','NUMBER(19)','N',1);
 check_col('DEFECTIVE_STOCK','PRODUCT_ID','NUMBER(19)','N',0);
 check_col('DEFECTIVE_STOCK','BATCH_ID','NUMBER(19)','Y',0);
 check_col('DEFECTIVE_STOCK','PURCHASE_ITEM_ID','NUMBER(19)','Y',0);
 check_col('DEFECTIVE_STOCK','RETURN_ITEM_ID','NUMBER(19)','Y',0);
 check_col('DEFECTIVE_STOCK','PARENT_DEFECTIVE_STOCK_ID','NUMBER(19)','Y',0);
 check_col('DEFECTIVE_STOCK','CREATED_BY_STAFF_ID','NUMBER(19)','N',0);
 check_col('DEFECTIVE_STOCK','UNIT_COST_AFN','NUMBER(19,2)','N',0);
 check_col('DEFECTIVE_STOCK','DETECTED_DATE','TIMESTAMP(6)','N',0);
 check_col('DEFECTIVE_STOCK','REASON','VARCHAR2(40 CHAR)','Y',0);
 dbms_output.put_line('Compatible DEFECTIVE_STOCK'); else dbms_output.put_line('Missing DEFECTIVE_STOCK'); end if;
 select count(*) into n from user_tables where table_name='INVENTORY_MOVEMENTS';
 if n=1 then
 select count(*) into n from user_tab_columns where table_name='INVENTORY_MOVEMENTS';
 if n<>17 then raise_application_error(-20002,'Column count mismatch INVENTORY_MOVEMENTS'); end if;
 check_col('INVENTORY_MOVEMENTS','MOVEMENT_ID','NUMBER(19)','N',1);
 check_col('INVENTORY_MOVEMENTS','BATCH_ID','NUMBER(19)','Y',0);
 check_col('INVENTORY_MOVEMENTS','DEFECTIVE_STOCK_ID','NUMBER(19)','Y',0);
 check_col('INVENTORY_MOVEMENTS','MOVEMENT_TYPE','VARCHAR2(40 CHAR)','N',0);
 check_col('INVENTORY_MOVEMENTS','MOVEMENT_ROLE','VARCHAR2(40 CHAR)','N',0);
 check_col('INVENTORY_MOVEMENTS','QTY','NUMBER(10,2)','N',0);
 check_col('INVENTORY_MOVEMENTS','OCCURRED_AT','TIMESTAMP(6)','N',0);
 check_col('INVENTORY_MOVEMENTS','CREATED_BY_STAFF_ID','NUMBER(19)','N',0);
 check_col('INVENTORY_MOVEMENTS','PURCHASE_ITEM_ID','NUMBER(19)','Y',0);
 check_col('INVENTORY_MOVEMENTS','SALE_ITEM_ID','NUMBER(19)','Y',0);
 check_col('INVENTORY_MOVEMENTS','RETURN_ITEM_ID','NUMBER(19)','Y',0);
 check_col('INVENTORY_MOVEMENTS','SOURCE_RECEIPT_MOVEMENT_ID','NUMBER(19)','Y',0);
 check_col('INVENTORY_MOVEMENTS','SOURCE_SALE_MOVEMENT_ID','NUMBER(19)','Y',0);
 check_col('INVENTORY_MOVEMENTS','REVERSAL_OF_MOVEMENT_ID','NUMBER(19)','Y',0);
 check_col('INVENTORY_MOVEMENTS','EVENT_GROUP','VARCHAR2(100 CHAR)','Y',0);
 check_col('INVENTORY_MOVEMENTS','ADJUSTMENT_REFERENCE','VARCHAR2(200 CHAR)','Y',0);
 check_col('INVENTORY_MOVEMENTS','IDEMPOTENCY_KEY','VARCHAR2(100 CHAR)','N',0);
 dbms_output.put_line('Compatible INVENTORY_MOVEMENTS'); else dbms_output.put_line('Missing INVENTORY_MOVEMENTS'); end if;
 select count(*) into n from user_tables where table_name='FINANCIAL_ACCOUNT';
 if n=1 then
 select count(*) into n from user_tab_columns where table_name='FINANCIAL_ACCOUNT';
 if n<>12 then raise_application_error(-20002,'Column count mismatch FINANCIAL_ACCOUNT'); end if;
 check_col('FINANCIAL_ACCOUNT','ACCOUNT_ID','NUMBER(19)','N',1);
 check_col('FINANCIAL_ACCOUNT','ACCOUNT_CODE','VARCHAR2(80 CHAR)','N',0);
 check_col('FINANCIAL_ACCOUNT','ACCOUNT_NAME','VARCHAR2(200 CHAR)','N',0);
 check_col('FINANCIAL_ACCOUNT','ACCOUNT_TYPE','VARCHAR2(40 CHAR)','N',0);
 check_col('FINANCIAL_ACCOUNT','PARTY_ID','NUMBER(19)','Y',0);
 check_col('FINANCIAL_ACCOUNT','HOLDER_NAME','VARCHAR2(200 CHAR)','Y',0);
 check_col('FINANCIAL_ACCOUNT','CUR_CODE','CHAR(3)','N',0);
 check_col('FINANCIAL_ACCOUNT','OPENING_BALANCE','NUMBER(19,2)','N',0);
 check_col('FINANCIAL_ACCOUNT','OPENING_AT','TIMESTAMP(6)','N',0);
 check_col('FINANCIAL_ACCOUNT','ACCOUNT_PURPOSE','VARCHAR2(40 CHAR)','N',0);
 check_col('FINANCIAL_ACCOUNT','STATUS','NUMBER(1)','N',0);
 check_col('FINANCIAL_ACCOUNT','CREATED_AT','TIMESTAMP(6)','N',0);
 dbms_output.put_line('Compatible FINANCIAL_ACCOUNT'); else dbms_output.put_line('Missing FINANCIAL_ACCOUNT'); end if;
 select count(*) into n from user_tables where table_name='PAYMENTS';
 if n=1 then
 select count(*) into n from user_tab_columns where table_name='PAYMENTS';
 if n<>21 then raise_application_error(-20002,'Column count mismatch PAYMENTS'); end if;
 check_col('PAYMENTS','PAYMENT_ID','NUMBER(19)','N',1);
 check_col('PAYMENTS','RECEIPT_NO','VARCHAR2(80 CHAR)','N',0);
 check_col('PAYMENTS','ACCOUNT_ID','NUMBER(19)','N',0);
 check_col('PAYMENTS','COUNTERPARTY_ACCOUNT_ID','NUMBER(19)','Y',0);
 check_col('PAYMENTS','EVENT_KIND','VARCHAR2(40 CHAR)','N',0);
 check_col('PAYMENTS','DIRECTION','VARCHAR2(40 CHAR)','N',0);
 check_col('PAYMENTS','AMOUNT','NUMBER(19,2)','N',0);
 check_col('PAYMENTS','EXCHANGE_RATE','NUMBER(18,8)','N',0);
 check_col('PAYMENTS','COUNTERPARTY_AMOUNT','NUMBER(19,2)','Y',0);
 check_col('PAYMENTS','COUNTERPARTY_EXCHANGE_RATE','NUMBER(18,8)','Y',0);
 check_col('PAYMENTS','SALE_ID','NUMBER(19)','Y',0);
 check_col('PAYMENTS','PURCHASE_ID','NUMBER(19)','Y',0);
 check_col('PAYMENTS','RETURN_ITEM_ID','NUMBER(19)','Y',0);
 check_col('PAYMENTS','SOURCE_PAYMENT_ID','NUMBER(19)','Y',0);
 check_col('PAYMENTS','EVENT_GROUP','VARCHAR2(100 CHAR)','Y',0);
 check_col('PAYMENTS','PAYMENT_DATE','TIMESTAMP(6)','N',0);
 check_col('PAYMENTS','CREATED_BY_STAFF_ID','NUMBER(19)','N',0);
 check_col('PAYMENTS','COUNTED_CASH_AMOUNT','NUMBER(19,2)','Y',0);
 check_col('PAYMENTS','DESCRIPTION','VARCHAR2(500 CHAR)','N',0);
 check_col('PAYMENTS','IDEMPOTENCY_KEY','VARCHAR2(100 CHAR)','N',0);
 check_col('PAYMENTS','SALARY_ID','NUMBER(19)','Y',0);
 dbms_output.put_line('Compatible PAYMENTS'); else dbms_output.put_line('Missing PAYMENTS'); end if;
 select count(*) into n from user_tables where table_name='EXPENSES';
 if n=1 then
 select count(*) into n from user_tab_columns where table_name='EXPENSES';
 if n<>12 then raise_application_error(-20002,'Column count mismatch EXPENSES'); end if;
 check_col('EXPENSES','EXPENSE_ID','NUMBER(19)','N',1);
 check_col('EXPENSES','ACCOUNT_ID','NUMBER(19)','N',0);
 check_col('EXPENSES','EXPENSE_CATEGORY','VARCHAR2(40 CHAR)','N',0);
 check_col('EXPENSES','TITLE','VARCHAR2(200 CHAR)','N',0);
 check_col('EXPENSES','AMOUNT','NUMBER(19,2)','N',0);
 check_col('EXPENSES','EXCHANGE_RATE','NUMBER(18,3)','N',0);
 check_col('EXPENSES','EXPENSE_DATE','TIMESTAMP(6)','N',0);
 check_col('EXPENSES','CREATED_BY_STAFF_ID','NUMBER(19)','N',0);
 check_col('EXPENSES','REVERSAL_OF_EXPENSE_ID','NUMBER(19)','Y',0);
 check_col('EXPENSES','DESCRIPTION','VARCHAR2(255)','Y',0);
 check_col('EXPENSES','IDEMPOTENCY_KEY','VARCHAR2(100 CHAR)','N',0);
 check_col('EXPENSES','SALARY_ID','NUMBER(19)','Y',0);
 dbms_output.put_line('Compatible EXPENSES'); else dbms_output.put_line('Missing EXPENSES'); end if;
 select count(*) into n from user_tables where table_name='STAFF_SALARIES';
 if n=1 then
 select count(*) into n from user_tab_columns where table_name='STAFF_SALARIES';
 if n<>11 then raise_application_error(-20002,'Column count mismatch STAFF_SALARIES'); end if;
 check_col('STAFF_SALARIES','SALARY_ID','NUMBER(19)','N',1);
 check_col('STAFF_SALARIES','STAFF_ID','NUMBER(19)','N',0);
 check_col('STAFF_SALARIES','SALARY_MONTH','DATE','N',0);
 check_col('STAFF_SALARIES','BASE_SALARY','NUMBER(19,2)','N',0);
 check_col('STAFF_SALARIES','BONUS','NUMBER(19,2)','N',0);
 check_col('STAFF_SALARIES','DEDUCTION','NUMBER(19,2)','N',0);
 check_col('STAFF_SALARIES','DUE_DATE','DATE','N',0);
 check_col('STAFF_SALARIES','DOCUMENT_STATUS','VARCHAR2(20 CHAR)','N',0);
 check_col('STAFF_SALARIES','CREATED_BY_STAFF_ID','NUMBER(19)','N',0);
 check_col('STAFF_SALARIES','NOTES','VARCHAR2(500 CHAR)','Y',0);
 check_col('STAFF_SALARIES','IDEMPOTENCY_KEY','VARCHAR2(100 CHAR)','N',0);
 dbms_output.put_line('Compatible STAFF_SALARIES'); else dbms_output.put_line('Missing STAFF_SALARIES'); end if;
 select count(*) into n from user_tables where table_name='AUDIT_LOG';
 if n=1 then
 select count(*) into n from user_tab_columns where table_name='AUDIT_LOG';
 if n<>9 then raise_application_error(-20002,'Column count mismatch AUDIT_LOG'); end if;
 check_col('AUDIT_LOG','AUDIT_ID','NUMBER(19)','N',1);
 check_col('AUDIT_LOG','STAFF_ID','NUMBER(19)','Y',0);
 check_col('AUDIT_LOG','ACTION_TYPE','VARCHAR2(80 CHAR)','N',0);
 check_col('AUDIT_LOG','TABLE_NAME','VARCHAR2(128 CHAR)','N',0);
 check_col('AUDIT_LOG','RECORD_ID','NUMBER(19)','Y',0);
 check_col('AUDIT_LOG','PREVIOUS_STATUS','VARCHAR2(40 CHAR)','Y',0);
 check_col('AUDIT_LOG','NEW_STATUS','VARCHAR2(40 CHAR)','Y',0);
 check_col('AUDIT_LOG','ACTION_DATE','TIMESTAMP(6)','N',0);
 check_col('AUDIT_LOG','DESCRIPTION','CLOB','N',0);
 dbms_output.put_line('Compatible AUDIT_LOG'); else dbms_output.put_line('Missing AUDIT_LOG'); end if;
end;
/

declare n number;
begin
 select count(*) into n from user_tables where table_name in ('STAFF','PARTIES','BRANDS','CATEGORIES','PRODUCTS','PURCHASES','PURCHASE_ITEMS','PRODUCT_BATCH','SALES','SALE_ITEMS','RETURNS','RETURN_ITEMS','DEFECTIVE_STOCK','INVENTORY_MOVEMENTS','FINANCIAL_ACCOUNT','PAYMENTS','EXPENSES','STAFF_SALARIES','AUDIT_LOG');
 if n<>19 then raise_application_error(-20500,'Existing deployment required. Use init.sql for a new schema.');end if;
end;
/
-- 05_procedures.sql
whenever sqlerror exit failure rollback
set define off
set serveroutput on
set sqlblanklines on
prompt 05_procedures
create or replace package fcsms_posting authid definer as
 function actor_id return number;
 procedure opening_stock(p_actor number,p_product number,p_qty number,p_cost number,p_reference varchar2);
 procedure post_purchase(p_actor number,p_id number,p_cash number,p_paid number,p_merge_item number default null,p_merge_batch number default null);
 procedure post_sale(p_actor number,p_id number,p_cash number,p_paid number,p_source number default null,p_apply number default 0,p_applications clob default null);
 procedure post_payment(p_actor number,p_cash number,p_other number,p_action varchar2,p_amount number,p_rate number,p_key varchar2,p_note varchar2,p_sale number default null,p_other_amount number default null,p_other_rate number default null);
 procedure reconcile_cash(p_actor number,p_cash number,p_count number,p_rate number,p_key varchar2,p_reason varchar2);
 procedure post_expense(p_actor number,p_cash number,p_category varchar2,p_title varchar2,p_amount number,p_rate number,p_key varchar2);
 procedure generate_salary(p_actor number,p_staff number,p_month date,p_due date,p_key varchar2);
 procedure post_salary(p_actor number,p_id number);
 procedure settle_salary(p_actor number,p_id number,p_cash number,p_paid number,p_debt number,p_offset number,p_authorization varchar2,p_cash_key varchar2,p_offset_key varchar2);
 procedure pay_salary(p_actor number,p_id number,p_cash number,p_amount number,p_key varchar2);
 procedure reverse_expense(p_actor number,p_id number,p_key varchar2,p_reason varchar2);
 procedure reverse_salary_payment(p_actor number,p_id number,p_key varchar2,p_reason varchar2);
 procedure reverse_salary_offset(p_actor number,p_id number,p_key varchar2,p_reason varchar2);
 procedure reverse_salary(p_actor number,p_id number,p_reason varchar2);
 procedure post_return(p_actor number,p_id number,p_account number default null,p_mode varchar2 default 'CASH');
 procedure resolve_return(p_actor number,p_id number,p_account number default null,p_mode varchar2 default 'CASH');
 procedure settle_refund(p_actor number,p_source number,p_account number,p_amount number,p_key varchar2,p_note varchar2);
 procedure quarantine_receipt(p_actor number,p_receipt number,p_qty number,p_reason varchar2,p_key varchar2);
 procedure dispose_quarantine(p_actor number,p_lot number,p_qty number,p_action varchar2,p_key varchar2,p_reason varchar2);
 procedure reverse_event(p_actor number,p_id number,p_key varchar2,p_reason varchar2);
 procedure reverse_document(p_actor number,p_type varchar2,p_id number,p_reason varchar2);
 procedure cancel_draft(p_actor number,p_type varchar2,p_id number,p_reason varchar2);
end fcsms_posting;
/
create or replace package body fcsms_posting as
 g_actor number;
 function actor_id return number is begin return g_actor; end;
 procedure require_ok(b boolean,msg varchar2) is
 begin if b then return; end if; raise_application_error(-20100,msg); end;
 procedure authorize_user(p_actor number,level_required number) is r varchar2(40);
 begin
 select role into r from staff where staff_id=p_actor and is_active=1;
 require_ok(level_required=0 or r='ADMIN' or (r='MANAGER' and level_required=1),'Role denied');
 g_actor:=p_actor;
 end;
 procedure log_it(t varchar2,k number,act varchar2,txt varchar2) is
 begin
 insert into audit_log(staff_id,table_name,record_id,action_type,action_date,description)
 values(g_actor,t,k,act,sys_extract_utc(systimestamp),txt);
 end;
 function acct(k number,typ varchar2,cc varchar2) return number is
 a financial_account%rowtype; b number;
 begin
 select * into a from financial_account where account_id=k for update;
 require_ok(a.status=1 and a.account_type=typ and a.cur_code=cc and a.opening_at<=sys_extract_utc(systimestamp),'Check account type, currency, opening date or state');
 select balance into b from v_account_balances where account_id=k;
 return b;
 end;
 procedure debt(party number,typ varchar2,cc varchar2) is k number;
 begin
 require_ok(party is not null,'Credit requires party');
 select account_id into k from financial_account where party_id=party and account_type=typ and account_purpose='GENERAL_DEBT' and cur_code=cc and status=1 for update;
 end;
 procedure pay(k number,kind varchar2,dir varchar2,amt number,rate number,req varchar2,txt varchar2,
 s number default null,b number default null,r number default null,cp number default null,src number default null,grp varchar2 default null,sal number default null,cnt number default null,other_amount number default null,other_rate number default null) is
 a financial_account%rowtype;bal number;idn number;
 begin
 select * into a from financial_account where account_id=k for update;
 bal:=acct(k,a.account_type,a.cur_code);
 require_ok(amt>0 and amt=round(amt,2) and (a.cur_code<>'AFN' or rate=1) and (dir='IN' or bal>=amt),'Invalid amount, FX or insufficient balance');
 insert into payments(receipt_no,account_id,event_kind,direction,amount,exchange_rate,created_by_staff_id,payment_date,description,idempotency_key,sale_id,purchase_id,return_item_id,counterparty_account_id,counterparty_amount,counterparty_exchange_rate,source_payment_id,event_group,salary_id,counted_cash_amount)
 values(rawtohex(sys_guid()),k,kind,dir,amt,rate,g_actor,sys_extract_utc(systimestamp),txt,req,s,b,r,cp,case when cp is not null then nvl(other_amount,amt) end,case when cp is not null then nvl(other_rate,rate) end,src,grp,sal,cnt) returning payment_id into idn;
 log_it('PAYMENTS',idn,kind,txt);
 end;
 procedure move_stock(k number,dir varchar2,kind varchar2,q number,pi number default null,si number default null,ri number default null,root_id number default null,issue number default null,rev number default null,p_ref varchar2 default null) is
 begin
 insert into inventory_movements(batch_id,movement_type,movement_role,qty,occurred_at,created_by_staff_id,purchase_item_id,sale_item_id,return_item_id,source_receipt_movement_id,source_sale_movement_id,reversal_of_movement_id,adjustment_reference,idempotency_key)
 values(k,dir,kind,q,sys_extract_utc(systimestamp),g_actor,pi,si,ri,root_id,issue,rev,p_ref,rawtohex(sys_guid()));
 update product_batch set remaining_qty=remaining_qty+case dir when 'IN' then q else -q end where batch_id=k;
 end;
 procedure issue_fifo(prod number,q number,si number,ri number,kind varchar2,pi number default null) is
 left_qty number:=q;take_qty number;
 begin
 for m in (select m.*,m.qty+nvl((select sum(case a.movement_type when 'IN' then a.qty else -a.qty end) from inventory_movements a where a.source_receipt_movement_id=m.movement_id and a.batch_id=m.batch_id),0) avail
 from inventory_movements m join product_batch b on b.batch_id=m.batch_id where b.product_id=prod and m.movement_role in ('OPENING_STOCK','SUPPLIER_PURCHASE','SUPPLIER_REPLACEMENT_IN') and m.movement_type='IN' and (pi is null or m.purchase_item_id=pi) order by m.occurred_at,m.movement_id) loop
 take_qty:=least(left_qty,m.avail);
 if take_qty>0 then
 move_stock(m.batch_id,'OUT',kind,take_qty,si=>si,ri=>ri,root_id=>m.movement_id);
 left_qty:=left_qty-take_qty;
 end if;
 exit when left_qty=0;
 end loop;
 require_ok(left_qty=0,'Insufficient receipt stock');
 end;
 procedure expense(k number,cat varchar2,txt varchar2,amt number,rate number,req varchar2,sal number default null,rev number default null) is
 cc char(3);bal number;idn number;
 begin
 select cur_code into cc from financial_account where account_id=k;
 bal:=acct(k,'CASH',cc);
 require_ok((rev is not null or bal>=amt) and amt=round(amt,2) and (cc<>'AFN' or rate=1) and (sal is null or cc='AFN'),'Expense balance or currency');
 insert into expenses(account_id,expense_category,title,amount,exchange_rate,expense_date,created_by_staff_id,reversal_of_expense_id,idempotency_key,salary_id)
 values(k,cat,txt,amt,rate,sys_extract_utc(systimestamp),g_actor,rev,req,sal) returning expense_id into idn;
 log_it('EXPENSES',idn,'EXPENSE',txt);
 end;
 procedure opening_stock(p_actor number,p_product number,p_qty number,p_cost number,p_reference varchar2) is
 k number;u varchar2(40);
begin
 savepoint sp_opening_stock;
 authorize_user(p_actor,2);
 select unit_of_measure into u from products where product_id=p_product and is_active=1 and sku not like 'SKU-REP-%' and sku not like 'SKU-SRV-%' for update;
 require_ok(p_qty=round(p_qty,2) and (u not in ('PCS','BOX','PAIRS') or trunc(p_qty)=p_qty),'Quantity precision');
 select count(*) into k from inventory_movements where adjustment_reference=p_reference and movement_role='OPENING_STOCK';
 require_ok(k=0,'Duplicate opening reference');
 insert into product_batch(product_id,is_opening_stock,init_qty,remaining_qty,unit_cost_afn,received_at) values(p_product,1,p_qty,0,p_cost,sys_extract_utc(systimestamp)) returning batch_id into k;
 move_stock(k,'IN','OPENING_STOCK',p_qty,p_ref=>p_reference);
 log_it('PRODUCT_BATCH',k,'OPENING_STOCK',p_reference);
 g_actor:=null;
exception when others then
 g_actor:=null; rollback to sp_opening_stock; raise;
end opening_stock;

 procedure post_purchase(p_actor number,p_id number,p_cash number,p_paid number,p_merge_item number default null,p_merge_batch number default null) is
 h purchases%rowtype;k number;n number:=0;total number:=0;cost number;bal number;merged boolean:=false;
begin
 savepoint sp_post_purchase;
 authorize_user(p_actor,1);
 select * into h from purchases where purchase_id=p_id and document_status='DRAFT' for update;
 select party_id into k from parties where party_id=h.party_id and party_type='SUPPLIER' and is_active=1;
 require_ok(h.purchase_date<=cast(systimestamp at time zone 'Asia/Kabul' as date) and ((p_merge_item is null and p_merge_batch is null) or (p_merge_item is not null and p_merge_batch is not null)),'Purchase date or merge selection');
 for l in (select i.*,p.unit_of_measure u,p.is_active,p.sku from purchase_items i join products p on p.product_id=i.product_id where purchase_id=p_id order by i.product_id,i.purchase_item_id for update of p.product_id,i.qty) loop
 require_ok(l.is_active=1 and l.u=l.unit_of_measure and l.sku not like 'SKU-SRV-%' and l.sku not like 'SKU-REP-%','Invalid stock product');
 n:=n+1;total:=total+round(l.qty*l.unit_cost,2);cost:=fn_convert_to_afn(l.unit_cost,h.exchange_rate);
 if l.purchase_item_id=p_merge_item then
 select b.batch_id into k from product_batch b where b.batch_id=p_merge_batch and b.is_opening_stock=0 and b.product_id=l.product_id and b.unit_cost_afn=cost
 and exists(select 1 from inventory_movements m join purchase_items i on i.purchase_item_id=m.purchase_item_id join purchases x on x.purchase_id=i.purchase_id where m.batch_id=b.batch_id and m.movement_role='SUPPLIER_PURCHASE' and x.party_id=h.party_id and x.document_status='POSTED') for update;
 update product_batch set init_qty=init_qty+l.qty where batch_id=k;merged:=true;
 else
 insert into product_batch(product_id,is_opening_stock,init_qty,remaining_qty,unit_cost_afn,received_at) values(l.product_id,0,l.qty,0,cost,sys_extract_utc(systimestamp)) returning batch_id into k;
 end if;
 move_stock(k,'IN','SUPPLIER_PURCHASE',l.qty,pi=>l.purchase_item_id);
 end loop;
 require_ok(n>0 and p_paid between 0 and total and (p_merge_item is null or merged),'Purchase amount, lines or merge');
 if p_paid<total then debt(h.party_id,'PEOPLE_LOAN_ON_SHOP',h.cur_code);end if;
 if p_paid>0 then bal:=acct(p_cash,'CASH',h.cur_code);pay(p_cash,'IMMEDIATE','OUT',p_paid,h.exchange_rate,'BUY-'||p_id,'Purchase',b=>p_id);end if;
 update purchases set document_status='POSTED' where purchase_id=p_id;
 g_actor:=null;
exception when others then
 g_actor:=null; rollback to sp_post_purchase; raise;
end post_purchase;

 procedure post_sale(p_actor number,p_id number,p_cash number,p_paid number,p_source number default null,p_apply number default 0,p_applications clob default null) is
 h sales%rowtype;applied_total number:=0; n number:=0;total number;bal number;src payments%rowtype;k number;
begin
 savepoint sp_post_sale;
 authorize_user(p_actor,0);
 select * into h from sales where sale_id=p_id and document_status='DRAFT' for update;
 require_ok(trim(h.invoice_no) is not null and h.sale_date<=cast(systimestamp at time zone 'Asia/Kabul' as date),'Invoice or sale date');
 total:=-h.discount;
 for l in (select i.*,p.unit_of_measure u,p.is_active,p.sku from sale_items i join products p on p.product_id=i.product_id where sale_id=p_id order by i.product_id,i.sale_item_id for update of p.product_id,i.qty) loop
 require_ok(l.is_active=1 and (l.u not in ('PCS','BOX','PAIRS') or l.qty=trunc(l.qty)),'Invalid product or quantity');
 n:=n+1;total:=total+round(l.qty*l.unit_price-l.discount,2);
 if l.sku not like 'SKU-SRV-%' and l.sku not like 'SKU-REP-%' then issue_fifo(l.product_id,l.qty,l.sale_item_id,null,'CUSTOMER_SALE');end if;
 end loop;
 require_ok(n>0 and p_paid>=0 and p_apply>=0 and ((p_source is null and p_apply=0) or (p_source is not null and p_apply>0)),'Invalid sale or applied source');
 for application in (
 select p_source source_id,p_apply amount from dual where p_apply>0
 union all
 select x.source_id,x.amount from json_table(p_applications,'$[*]' error on error columns(source_id number path '$.source_id' error on error, amount number path '$.amount' error on error)) x
 order by source_id) loop
 select * into src from payments where payment_id=application.source_id and ((event_kind='ADVANCE' and sale_id=p_id) or (event_kind='REFUND' and direction='IN')) for update;
 select account_id into k from financial_account where account_id=nvl(src.counterparty_account_id,src.account_id) and party_id=h.customer_id and cur_code=h.cur_code and account_purpose in ('DEPOSIT','STORE_CREDIT');
 select nvl(sum(case when p.event_kind='REVERSAL' then nvl(p.counterparty_amount,p.amount) else p.amount end-nvl((select sum(z.amount) from payments z where z.source_payment_id=p.payment_id and z.event_kind='REVERSAL'),0)),0) into bal from payments p where p.source_payment_id=src.payment_id;
 require_ok(application.amount>0 and application.amount+bal<=nvl(src.counterparty_amount,src.amount),'Source exhausted');
 pay(k,'IMMEDIATE','OUT',application.amount,h.exchange_rate,'APPLY-'||p_id||'-'||src.payment_id,'Credit applied',s=>p_id,src=>src.payment_id);
 applied_total:=applied_total+application.amount;
 end loop;
 require_ok(p_paid+applied_total<=total,'Tender exceeds sale');
 if p_paid+applied_total<total then debt(h.customer_id,'LOAN_ON_PEOPLE',h.cur_code);end if;
 if p_paid>0 then bal:=acct(p_cash,'CASH',h.cur_code);pay(p_cash,'IMMEDIATE','IN',p_paid,h.exchange_rate,'SELL-'||p_id,'Sale',s=>p_id);end if;
 update sales set document_status='POSTED' where sale_id=p_id;
 g_actor:=null;
exception when others then
 g_actor:=null; rollback to sp_post_sale; raise;
end post_sale;

 procedure post_payment(p_actor number,p_cash number,p_other number,p_action varchar2,p_amount number,p_rate number,p_key varchar2,p_note varchar2,p_sale number default null,p_other_amount number default null,p_other_rate number default null) is
 a financial_account%rowtype;c financial_account%rowtype;bal number;dir varchar2(3);k number; native_amount number; native_rate number;
begin
 savepoint sp_post_payment;
 authorize_user(p_actor,1);
 for v in (select account_id from financial_account where account_id in (p_cash,p_other) order by account_id for update) loop null;end loop;
 select * into a from financial_account where account_id=p_other and status=1;
 select * into c from financial_account where account_id=p_cash and account_type='CASH';
 bal:=acct(p_other,a.account_type,a.cur_code);
 native_amount:=nvl(p_other_amount,p_amount);
 native_rate:=nvl(p_other_rate,p_rate);
 if c.cur_code=a.cur_code then
 require_ok(native_amount=p_amount and native_rate=p_rate,'Same currency snapshots must agree');
 else
 require_ok(p_other_amount is not null and p_other_rate is not null,'Cross-currency amount and rate required');
 end if;
 require_ok(native_rate>0 and native_rate=round(native_rate,8) and p_rate=round(p_rate,8)
 and native_amount>0 and native_amount=round(native_amount,2)
 and (a.cur_code<>'AFN' or native_rate=1)
 and round(p_amount*p_rate,2)=round(native_amount*native_rate,2),'Inconsistent executed conversion');
 require_ok(p_action='ADVANCE' or p_sale is null,'Unexpected sale');
 if p_action='ADVANCE' then
 select sale_id into k from sales where sale_id=p_sale and customer_id=a.party_id and document_status='DRAFT' and cur_code=a.cur_code for update;
 require_ok(a.account_purpose='DEPOSIT','Deposit required');dir:='IN';
 elsif p_action='TRANSFER' then
 require_ok(a.account_type='CASH' and p_cash<>p_other,'Transfer accounts');
 pay(p_cash,'TRANSFER','OUT',p_amount,p_rate,p_key,p_note,grp=>p_key);
 pay(p_other,'TRANSFER','IN',native_amount,native_rate,'IN-'||p_key,p_note,grp=>p_key);
 else
 require_ok(a.account_purpose='GENERAL_DEBT' and p_action in ('ACCOUNT_SETTLEMENT','CASH_LOAN'),'Invalid debt action');
 require_ok(p_action='CASH_LOAN' or bal>=native_amount,'Excess settlement');
 dir:=case when (a.account_type='LOAN_ON_PEOPLE' and p_action='ACCOUNT_SETTLEMENT') or (a.account_type='PEOPLE_LOAN_ON_SHOP' and p_action='CASH_LOAN') then 'IN' else 'OUT' end;
 end if;
 if p_action<>'TRANSFER' then pay(p_cash,p_action,dir,p_amount,p_rate,p_key,p_note,s=>p_sale,cp=>p_other,other_amount=>native_amount,other_rate=>native_rate);end if;
 g_actor:=null;
exception when others then
 g_actor:=null; rollback to sp_post_payment; raise;
end post_payment;

 procedure reconcile_cash(p_actor number,p_cash number,p_count number,p_rate number,p_key varchar2,p_reason varchar2) is
 cc char(3);diff number;
begin
 savepoint sp_reconcile_cash;
 authorize_user(p_actor,2);
 select cur_code into cc from financial_account where account_id=p_cash;
 diff:=p_count-acct(p_cash,'CASH',cc);
 require_ok(trim(p_reason) is not null and p_count>=0,'Count and reason required');
 if diff<>0 then pay(p_cash,'CASH_ADJUSTMENT',case when diff>0 then 'IN' else 'OUT' end,abs(diff),p_rate,p_key,p_reason,cnt=>p_count);end if;
 log_it('FINANCIAL_ACCOUNT',p_cash,'RECONCILE',p_reason||' counted '||p_count);
 g_actor:=null;
exception when others then
 g_actor:=null; rollback to sp_reconcile_cash; raise;
end reconcile_cash;

 procedure post_expense(p_actor number,p_cash number,p_category varchar2,p_title varchar2,p_amount number,p_rate number,p_key varchar2) is
begin
 savepoint sp_post_expense;
 authorize_user(p_actor,1);
 require_ok(p_category<>'SALARY','Use pay_salary');
 expense(p_cash,p_category,p_title,p_amount,p_rate,p_key);
 g_actor:=null;
exception when others then
 g_actor:=null; rollback to sp_post_expense; raise;
end post_expense;

 procedure generate_salary(p_actor number,p_staff number,p_month date,p_due date,p_key varchar2) is
 b number;
begin
 savepoint sp_generate_salary;
 authorize_user(p_actor,2);
 select salary into b from staff where staff_id=p_staff and is_active=1 and salary is not null and hire_date<add_months(p_month,1) for update;
 insert into staff_salaries(staff_id,salary_month,base_salary,due_date,document_status,created_by_staff_id,idempotency_key) values(p_staff,p_month,b,p_due,'DRAFT',p_actor,p_key);
 g_actor:=null;
exception when others then
 g_actor:=null; rollback to sp_generate_salary; raise;
end generate_salary;

 procedure post_salary(p_actor number,p_id number) is
begin
 savepoint sp_post_salary;
 authorize_user(p_actor,2);
 update staff_salaries set document_status='POSTED' where salary_id=p_id and document_status='DRAFT';
 require_ok(sql%rowcount=1,'Salary is not a draft');
 g_actor:=null;
exception when others then
 g_actor:=null; rollback to sp_post_salary; raise;
end post_salary;

 procedure settle_salary(p_actor number,p_id number,p_cash number,p_paid number,p_debt number,p_offset number,p_authorization varchar2,p_cash_key varchar2,p_offset_key varchar2) is
 k number;bal number;party number;
begin
 savepoint sp_settle_salary;
 authorize_user(p_actor,1);
 select staff_id into k from staff_salaries where salary_id=p_id and document_status='POSTED' for update;
 select remaining_amount into bal from v_staff_salary_summary where salary_id=p_id;
 require_ok(p_paid>=0 and p_offset>=0 and p_paid+p_offset>0 and p_paid+p_offset<=bal,'Salary balance');
 for v in (select account_id from financial_account where account_id in (p_cash,p_debt) order by account_id for update) loop null;end loop;
 if p_offset>0 then
 select party_id into party from staff where staff_id=k for update;
 select account_id into k from financial_account where account_id=p_debt and party_id=party and cur_code='AFN' and account_type='LOAN_ON_PEOPLE' and account_purpose='GENERAL_DEBT';
 require_ok(trim(p_authorization) is not null,'Employee authorization required');
 pay(k,'SALARY_OFFSET','OUT',p_offset,1,p_offset_key,p_authorization,sal=>p_id);
 end if;
 if p_paid>0 then expense(p_cash,'SALARY','Salary '||p_id,p_paid,1,p_cash_key,p_id);end if;
 g_actor:=null;
exception when others then
 g_actor:=null; rollback to sp_settle_salary; raise;
end settle_salary;

 procedure pay_salary(p_actor number,p_id number,p_cash number,p_amount number,p_key varchar2) is
begin
 savepoint sp_pay_salary;
 authorize_user(p_actor,1);
 settle_salary(p_actor,p_id,p_cash,p_amount,null,0,null,p_key,null);
 g_actor:=null;
exception when others then
 g_actor:=null; rollback to sp_pay_salary; raise;
end pay_salary;

 procedure reverse_expense(p_actor number,p_id number,p_key varchar2,p_reason varchar2) is
 e expenses%rowtype;k number;
begin
 savepoint sp_reverse_expense;
 authorize_user(p_actor,2);
 select * into e from expenses where expense_id=p_id and reversal_of_expense_id is null;
 if e.salary_id is not null then select salary_id into k from staff_salaries where salary_id=e.salary_id and document_status='POSTED' for update;end if;
 require_ok(trim(p_reason) is not null,'Reason required');
 expense(e.account_id,e.expense_category,p_reason,e.amount,e.exchange_rate,p_key,e.salary_id,e.expense_id);
 g_actor:=null;
exception when others then
 g_actor:=null; rollback to sp_reverse_expense; raise;
end reverse_expense;

 procedure reverse_salary_payment(p_actor number,p_id number,p_key varchar2,p_reason varchar2) is
 k number;
begin
 savepoint sp_reverse_salary_payment;
 authorize_user(p_actor,2);
 select salary_id into k from expenses where expense_id=p_id and salary_id is not null;
 reverse_expense(p_actor,p_id,p_key,p_reason);
 g_actor:=null;
exception when others then
 g_actor:=null; rollback to sp_reverse_salary_payment; raise;
end reverse_salary_payment;

 procedure reverse_salary_offset(p_actor number,p_id number,p_key varchar2,p_reason varchar2) is
 p payments%rowtype;k number;
begin
 savepoint sp_reverse_salary_offset;
 authorize_user(p_actor,2);
 select * into p from payments where payment_id=p_id and event_kind='SALARY_OFFSET';
 select salary_id into k from staff_salaries where salary_id=p.salary_id and document_status='POSTED' for update;
 require_ok(trim(p_reason) is not null,'Reason required');
 update financial_account set status=1 where account_id=p.account_id and status=0;
 if sql%rowcount=1 then log_it('FINANCIAL_ACCOUNT',p.account_id,'REOPEN',p_reason);end if;
 pay(p.account_id,'REVERSAL','IN',p.amount,1,p_key,p_reason,src=>p_id,sal=>p.salary_id);
 g_actor:=null;
exception when others then
 g_actor:=null; rollback to sp_reverse_salary_offset; raise;
end reverse_salary_offset;

 procedure reverse_salary(p_actor number,p_id number,p_reason varchar2) is
 k number;
begin
 savepoint sp_reverse_salary;
 authorize_user(p_actor,2);
 select salary_id into k from staff_salaries where salary_id=p_id and document_status='POSTED' for update;
 select paid_amount into k from v_staff_salary_summary where salary_id=p_id;
 require_ok(k=0 and trim(p_reason) is not null,'Reverse salary settlements first and provide reason');
 update staff_salaries set document_status='REVERSED' where salary_id=p_id;
 log_it('STAFF_SALARIES',p_id,'REASON',p_reason);
 g_actor:=null;
exception when others then
 g_actor:=null; rollback to sp_reverse_salary; raise;
end reverse_salary;

 procedure post_return(p_actor number,p_id number,p_account number default null,p_mode varchar2 default 'CASH') is
 h returns%rowtype;par returns%rowtype; origin returns%rowtype; prior_issue boolean:=false;prod number;party number;allowed number;used number;left_qty number;q number;price number;amt number;bal number;cnt number:=0;sku_code varchar2(80);a financial_account%rowtype;dir varchar2(3);kind varchar2(40);k number;issued number;w_end date;u varchar2(40);
begin
 savepoint sp_post_return;
 authorize_user(p_actor,1);
 select * into h from returns where return_id=p_id and document_status='DRAFT' for update;
 require_ok(h.return_date<=cast(systimestamp at time zone 'Asia/Kabul' as date),'Future return');
 if h.parent_return_id is not null then
 select * into par from returns where return_id=h.parent_return_id and document_status='POSTED' and return_type=h.return_type and cur_code=h.cur_code for update;
 prior_issue:=par.return_type='CUSTOMER' and par.return_direction='TO' and h.return_direction='FROM' and par.resolution_type in ('EXCHANGE','REPLACEMENT');
 require_ok((prior_issue or (par.resolution_type='INTAKE' and h.resolution_type<>'INTAKE')) and h.party_id is null and h.sale_id is null and h.purchase_id is null,'Resolution must inherit intake');
 else par:=h;
 end if;
 origin:=par;
 while origin.parent_return_id is not null loop
 k:=origin.parent_return_id;
 select * into origin from returns where return_id=k and document_status='POSTED';
 end loop;
 if origin.return_type='CUSTOMER' then
 select customer_id into party from sales where sale_id=origin.sale_id and document_status='POSTED' and cur_code=h.cur_code for update;
 elsif origin.purchase_id is not null then
 select party_id into party from purchases where purchase_id=origin.purchase_id and document_status='POSTED' and cur_code=h.cur_code for update;
 else
 select party_id into party from parties where party_id=origin.party_id and party_type='SUPPLIER';
 select staff_id into k from staff where staff_id=p_actor and role='ADMIN';
 require_ok(origin.notes is not null,'Document unreferenced supplier approval');
 end if;
 for l in (select * from return_items where return_id=p_id order by return_item_id for update) loop
 cnt:=cnt+1;amt:=0;kind:='REFUND';w_end:=null;
 require_ok(l.defective_stock_id is null or (h.return_type='SUPPLIER' and h.return_direction='TO' and h.parent_return_id is null),'Unexpected defective lot');
 if h.parent_return_id is null or prior_issue then
 require_ok((prior_issue or l.parent_return_item_id is null) and l.reason is not null and (l.reason<>'OTHER' or h.notes is not null) and h.resolution_type in ('INTAKE','REFUND','STORE_CREDIT'),'Intake source or reason');
 if h.return_type='CUSTOMER' then
 require_ok(h.return_direction='FROM' and l.purchase_item_id is null,'Customer intake direction');
 if prior_issue then
 select i.qty,i.unit_value,min(b.product_id) into allowed,price,prod from return_items i join inventory_movements m on m.return_item_id=i.return_item_id and m.movement_role in ('EXCHANGE_OUT','CUSTOMER_REPLACEMENT_OUT') join product_batch b on b.batch_id=m.batch_id where i.return_id=par.return_id and i.return_item_id=l.parent_return_item_id group by i.qty,i.unit_value;
 require_ok(l.sale_item_id is null,'Prior outgoing item is the source');
 else
 select i.product_id,i.qty,round((i.qty*i.unit_price-i.discount)*(1-nvl(s.discount/nullif((select sum(round(x.qty*x.unit_price-x.discount,2)) from sale_items x where x.sale_id=s.sale_id),0),0))/i.qty,2)
 into prod,allowed,price from sale_items i join sales s on s.sale_id=i.sale_id where i.sale_item_id=l.sale_item_id and i.sale_id=h.sale_id;
 end if;
 else
 require_ok(h.return_direction='TO' and l.sale_item_id is null,'Supplier intake direction');
 if h.purchase_id is not null then
 select product_id,qty,unit_cost into prod,allowed,price from purchase_items where purchase_item_id=l.purchase_item_id and purchase_id=h.purchase_id;
 else
 require_ok(l.purchase_item_id is null and l.product_id is not null,'Unreferenced item');
 prod:=l.product_id;allowed:=l.qty;price:=l.unit_value;
 end if;
 end if;
 select nvl(sum(i.qty),0) into used from return_items i join returns r on r.return_id=i.return_id where (r.document_status='POSTED' or (r.return_id=p_id and i.return_item_id<l.return_item_id)) and ((i.parent_return_item_id is null and (i.sale_item_id=l.sale_item_id or i.purchase_item_id=l.purchase_item_id)) or i.parent_return_item_id=l.parent_return_item_id);
 require_ok(used+l.qty<=allowed and l.unit_value<=price and (l.product_id is null or l.product_id=prod),'Return quantity, product or value');
 select sku,unit_of_measure into sku_code,u from products where product_id=prod for update;
 require_ok(u not in ('PCS','BOX','PAIRS') or trunc(l.qty)=l.qty,'Whole units required');
 if h.return_type='SUPPLIER' then
 if l.defective_stock_id is not null then
 select defective_stock_id into k from defective_stock where defective_stock_id=l.defective_stock_id and product_id=prod for update;
 select sum(case movement_type when 'IN' then qty else -qty end),min(source_receipt_movement_id) into bal,issued from inventory_movements where defective_stock_id=k;
 require_ok(bal>=l.qty,'Insufficient quarantine stock');
 if l.purchase_item_id is not null then
 select movement_id into issued from inventory_movements where movement_id=issued and purchase_item_id=l.purchase_item_id;
 end if;
 insert into inventory_movements(defective_stock_id,movement_type,movement_role,qty,occurred_at,created_by_staff_id,return_item_id,source_receipt_movement_id,idempotency_key)
 values(k,'OUT','SUPPLIER_RETURN',l.qty,sys_extract_utc(systimestamp),p_actor,l.return_item_id,issued,rawtohex(sys_guid()));
 else
 issue_fifo(prod,l.qty,null,l.return_item_id,'SUPPLIER_RETURN',l.purchase_item_id);
 end if;
 elsif sku_code not like 'SKU-SRV-%' and sku_code not like 'SKU-REP-%' then
 left_qty:=l.qty;
 for m in (select m.*,m.qty-nvl((select sum(case x.movement_type when 'IN' then x.qty else -x.qty end) from inventory_movements x where x.source_sale_movement_id=m.movement_id),0) avail from inventory_movements m where (sale_item_id=l.sale_item_id and movement_role='CUSTOMER_SALE') or (return_item_id=l.parent_return_item_id and movement_role in ('EXCHANGE_OUT','CUSTOMER_REPLACEMENT_OUT')) order by occurred_at desc,movement_id desc) loop
 q:=least(left_qty,m.avail);
 if q>0 then
 if l.condition_status='SELLABLE' then
 move_stock(m.batch_id,'IN','CUSTOMER_RETURN',q,ri=>l.return_item_id,root_id=>m.source_receipt_movement_id,issue=>m.movement_id);
 else
 select unit_cost_afn into bal from product_batch where batch_id=m.batch_id;
 insert into defective_stock(product_id,batch_id,return_item_id,created_by_staff_id,unit_cost_afn,detected_date)
 values(prod,m.batch_id,l.return_item_id,g_actor,bal,sys_extract_utc(systimestamp)) returning defective_stock_id into issued;
 insert into inventory_movements(defective_stock_id,movement_type,movement_role,qty,occurred_at,created_by_staff_id,return_item_id,source_receipt_movement_id,source_sale_movement_id,idempotency_key)
 values(issued,'IN','DEFECTIVE_QUARANTINE',q,sys_extract_utc(systimestamp),g_actor,l.return_item_id,m.source_receipt_movement_id,m.movement_id,rawtohex(sys_guid()));
 end if;
 left_qty:=left_qty-q;end if;
 exit when left_qty=0;
 end loop;
 require_ok(left_qty=0,'Return exceeds actual issues');
 end if;
 else
 select i.qty,i.unit_value,coalesce(i.product_id,s.product_id,b.product_id),
 case s.warranty_unit when 'DAY' then d.sale_date+s.warranty_duration when 'WEEK' then d.sale_date+7*s.warranty_duration when 'MONTH' then add_months(d.sale_date,s.warranty_duration) when 'YEAR' then add_months(d.sale_date,12*s.warranty_duration) end
 into allowed,price,prod,w_end from return_items i left join sale_items s on s.sale_item_id=i.sale_item_id left join sales d on d.sale_id=s.sale_id left join purchase_items b on b.purchase_item_id=i.purchase_item_id where i.return_id=par.return_id and i.return_item_id=l.parent_return_item_id;
 select nvl(sum(i.qty),0) into used from return_items i join returns r on r.return_id=i.return_id where i.parent_return_item_id=l.parent_return_item_id and (r.document_status='POSTED' or (r.return_id=p_id and i.return_item_id<l.return_item_id));
 require_ok(used+l.qty<=allowed and l.sale_item_id is null and l.purchase_item_id is null,'Invalid resolution slice');
 if h.resolution_type in ('EXCHANGE','REPLACEMENT') then
 require_ok(par.return_direction<>h.return_direction,'Resolution direction');
 if prod is null or (h.resolution_type='REPLACEMENT' and w_end is null) then
 for ancestor in (select i.*,level depth from return_items i start with i.return_item_id=l.parent_return_item_id connect by nocycle prior i.parent_return_item_id=i.return_item_id order by depth) loop
 if prod is null then prod:=ancestor.product_id;end if;
 if ancestor.warranty_policy='NONE' then exit;end if;
 if ancestor.warranty_policy='RENEW' then
 select case ancestor.replacement_warranty_unit when 'DAY' then return_date+ancestor.replacement_warranty_duration when 'WEEK' then return_date+7*ancestor.replacement_warranty_duration when 'MONTH' then add_months(return_date,ancestor.replacement_warranty_duration) when 'YEAR' then add_months(return_date,12*ancestor.replacement_warranty_duration) end into w_end from returns where return_id=ancestor.return_id;
 exit;
 elsif ancestor.sale_item_id is not null then
 select nvl(prod,i.product_id),case i.warranty_unit when 'DAY' then d.sale_date+i.warranty_duration when 'WEEK' then d.sale_date+7*i.warranty_duration when 'MONTH' then add_months(d.sale_date,i.warranty_duration) when 'YEAR' then add_months(d.sale_date,12*i.warranty_duration) end into prod,w_end from sale_items i join sales d on d.sale_id=i.sale_id where i.sale_item_id=ancestor.sale_item_id;
 exit;
 end if;
 end loop;
 end if;
 if h.resolution_type='REPLACEMENT' and h.return_type='CUSTOMER' then
 require_ok(fn_get_warranty_status(w_end,par.return_date)='ACTIVE' and l.warranty_policy is not null,'Warranty eligibility');
 end if;
 prod:=nvl(l.product_id,prod);
 select unit_of_measure into u from products where product_id=prod and is_active=1 and sku not like 'SKU-SRV-%' and sku not like 'SKU-REP-%' for update;
 require_ok(u not in ('PCS','BOX','PAIRS') or trunc(l.qty)=l.qty,'Whole units required');
 if h.return_type='CUSTOMER' then
 issue_fifo(prod,l.qty,null,l.return_item_id,case when h.resolution_type='EXCHANGE' then 'EXCHANGE_OUT' else 'CUSTOMER_REPLACEMENT_OUT' end);
 else
 insert into product_batch(product_id,is_opening_stock,init_qty,remaining_qty,unit_cost_afn,received_at) values(prod,0,l.qty,0,fn_convert_to_afn(l.unit_value,h.exchange_rate),sys_extract_utc(systimestamp)) returning batch_id into k;
 move_stock(k,'IN','SUPPLIER_REPLACEMENT_IN',l.qty,ri=>l.return_item_id);
 end if;
 kind:='EXCHANGE_SETTLEMENT';amt:=round((price-l.unit_value)*l.qty,2);
 else
 require_ok(par.return_direction=h.return_direction and l.unit_value<=price,'Monetary resolution');
 end if;
 end if;
 if h.resolution_type in ('REFUND','STORE_CREDIT') then amt:=round(l.qty*l.unit_value,2);end if;
 if amt<>0 then
 dir:=case when h.return_type='CUSTOMER' then 'OUT' else 'IN' end;
 if amt<0 then dir:=case dir when 'OUT' then 'IN' else 'OUT' end;end if;
 select * into a from financial_account where account_id=p_account and cur_code=h.cur_code for update;
 if h.resolution_type='STORE_CREDIT' then
 require_ok(a.party_id=party and h.return_type='CUSTOMER' and a.account_purpose='STORE_CREDIT','Customer store credit required');dir:='IN';
 elsif p_mode='DEFER' then
 require_ok(a.party_id=party and a.account_purpose='REFUND' and h.return_type='CUSTOMER' and amt>0,'Customer refund liability required');dir:='IN';
 elsif p_mode='DEBT' then
 require_ok(kind='EXCHANGE_SETTLEMENT' and amt<0 and a.party_id=party and a.account_purpose='GENERAL_DEBT'
 and a.account_type=case h.return_type when 'CUSTOMER' then 'LOAN_ON_PEOPLE' else 'PEOPLE_LOAN_ON_SHOP' end,'Exchange difference account mismatch');dir:='IN';
 elsif p_mode='OFFSET' then
 require_ok(amt>0 and a.party_id=party and a.account_purpose='GENERAL_DEBT' and a.account_type=case when h.return_type='CUSTOMER' then 'LOAN_ON_PEOPLE' else 'PEOPLE_LOAN_ON_SHOP' end,'Debt account mismatch');
 dir:='OUT';if kind='REFUND' then kind:='RETURN_OFFSET';end if;
 else require_ok(p_mode='CASH' and a.account_type='CASH','Cash account required');
 end if;
 pay(p_account,kind,dir,abs(amt),h.exchange_rate,'RET-'||l.return_item_id,'Return settlement',r=>l.return_item_id);
 end if;
 end loop;
 require_ok(cnt>0,'No return lines');
 update returns set document_status='POSTED' where return_id=p_id;
 g_actor:=null;
exception when others then
 g_actor:=null; rollback to sp_post_return; raise;
end post_return;

 procedure resolve_return(p_actor number,p_id number,p_account number default null,p_mode varchar2 default 'CASH') is
 k number;
begin
 savepoint sp_resolve_return;
 authorize_user(p_actor,1);
 select parent_return_id into k from returns where return_id=p_id and parent_return_id is not null;
 post_return(p_actor,p_id,p_account,p_mode);
 g_actor:=null;
exception when others then
 g_actor:=null; rollback to sp_resolve_return; raise;
end resolve_return;

 procedure settle_refund(p_actor number,p_source number,p_account number,p_amount number,p_key varchar2,p_note varchar2) is
 source_row payments%rowtype;
 liability financial_account%rowtype;
 destination financial_account%rowtype;
 used_amount number;
 balance_now number;
begin
 savepoint refund_work;
 authorize_user(p_actor,1);
 select * into source_row from payments where payment_id=p_source and event_kind='REFUND' and direction='IN' for update;
 for a in (select account_id from financial_account where account_id in (p_account,source_row.account_id) order by account_id for update) loop null;end loop;
 select * into liability from financial_account where account_id=source_row.account_id and account_purpose='REFUND';
 select * into destination from financial_account where account_id=p_account and cur_code=liability.cur_code and status=1;
 balance_now:=acct(liability.account_id,liability.account_type,liability.cur_code);
 select nvl(sum(p.amount-nvl((select sum(v.amount) from payments v where v.source_payment_id=p.payment_id and v.event_kind='REVERSAL'),0)),0)
 into used_amount from payments p where p.source_payment_id=p_source;
 require_ok(balance_now>=p_amount and used_amount+p_amount<=source_row.amount,'Refund entitlement exhausted');
 if destination.account_type='CASH' then
 pay(p_account,'REFUND','OUT',p_amount,source_row.exchange_rate,p_key,p_note,r=>source_row.return_item_id,cp=>liability.account_id,src=>p_source);
 else
 require_ok(destination.account_type='LOAN_ON_PEOPLE' and destination.account_purpose='GENERAL_DEBT' and destination.party_id=liability.party_id,'Customer debt account required');
 pay(p_account,'RETURN_OFFSET','OUT',p_amount,source_row.exchange_rate,p_key,p_note,r=>source_row.return_item_id,cp=>liability.account_id,src=>p_source);
 end if;
 g_actor:=null;
exception when others then g_actor:=null; rollback to refund_work; raise;
end;
 procedure quarantine_receipt(p_actor number,p_receipt number,p_qty number,p_reason varchar2,p_key varchar2) is
 root inventory_movements%rowtype;
 stock product_batch%rowtype;
 lot_id number;
 available number;
 unit_name products.unit_of_measure%type;
begin
 savepoint receipt_work;
 authorize_user(p_actor,1);
 select * into root from inventory_movements where movement_id=p_receipt and movement_role in ('OPENING_STOCK','SUPPLIER_PURCHASE','SUPPLIER_REPLACEMENT_IN') and movement_type='IN';
 select * into stock from product_batch where batch_id=root.batch_id;
 select unit_of_measure into unit_name from products where product_id=stock.product_id for update;
 select sum(case movement_type when 'IN' then qty else -qty end) into available from inventory_movements where batch_id=root.batch_id and (movement_id=p_receipt or source_receipt_movement_id=p_receipt);
 require_ok(p_qty>0 and p_qty=round(p_qty,2) and p_qty<=available and (unit_name not in ('PCS','BOX','PAIRS') or trunc(p_qty)=p_qty) and p_reason is not null,'Invalid quarantine amount or diagnosis');
 insert into defective_stock(product_id,batch_id,purchase_item_id,created_by_staff_id,unit_cost_afn,detected_date,reason)
 values(stock.product_id,root.batch_id,root.purchase_item_id,p_actor,stock.unit_cost_afn,sys_extract_utc(systimestamp),p_reason) returning defective_stock_id into lot_id;
 insert into inventory_movements(batch_id,movement_type,movement_role,qty,occurred_at,created_by_staff_id,source_receipt_movement_id,event_group,idempotency_key)
 values(root.batch_id,'OUT','DEFECTIVE_QUARANTINE',p_qty,sys_extract_utc(systimestamp),p_actor,p_receipt,p_key,p_key);
 update product_batch set remaining_qty=remaining_qty-p_qty where batch_id=root.batch_id;
 insert into inventory_movements(defective_stock_id,movement_type,movement_role,qty,occurred_at,created_by_staff_id,source_receipt_movement_id,event_group,idempotency_key)
 values(lot_id,'IN','DEFECTIVE_QUARANTINE',p_qty,sys_extract_utc(systimestamp),p_actor,p_receipt,p_key,'IN-'||p_key);
 log_it('DEFECTIVE_STOCK',lot_id,'QUARANTINE',p_reason);g_actor:=null;
exception when others then g_actor:=null; rollback to receipt_work; raise;
end;
 procedure dispose_quarantine(p_actor number,p_lot number,p_qty number,p_action varchar2,p_key varchar2,p_reason varchar2) is
 lot defective_stock%rowtype;
 available number;
 root_id number;
 roots number;
 product_key number;
 child_id number;
 unit_name products.unit_of_measure%type;
begin
 savepoint lot_work;
 authorize_user(p_actor,2);
 select product_id into product_key from defective_stock where defective_stock_id=p_lot;
 select unit_of_measure into unit_name from products where product_id=product_key for update;
 select * into lot from defective_stock where defective_stock_id=p_lot for update;
 select sum(case movement_type when 'IN' then qty else -qty end),min(source_receipt_movement_id),count(distinct source_receipt_movement_id)
 into available,root_id,roots from inventory_movements where defective_stock_id=p_lot;
 require_ok(p_action in ('RESTORE','WRITE_OFF','SPLIT') and p_qty>0 and p_qty<=available and p_qty=round(p_qty,2)
 and (unit_name not in ('PCS','BOX','PAIRS') or trunc(p_qty)=p_qty) and trim(p_reason) is not null,'Invalid lot disposition');
 insert into inventory_movements(defective_stock_id,movement_type,movement_role,qty,occurred_at,created_by_staff_id,source_receipt_movement_id,event_group,idempotency_key)
 values(p_lot,'OUT','DEFECTIVE_'||p_action,p_qty,sys_extract_utc(systimestamp),p_actor,root_id,p_key,p_key);
 if p_action='RESTORE' then
 require_ok(roots=1 and lot.batch_id is not null,'Restore requires a traceable receipt');
 insert into inventory_movements(batch_id,movement_type,movement_role,qty,occurred_at,created_by_staff_id,source_receipt_movement_id,event_group,idempotency_key)
 values(lot.batch_id,'IN','DEFECTIVE_RESTORE',p_qty,sys_extract_utc(systimestamp),p_actor,root_id,p_key,'IN-'||p_key);
 update product_batch set remaining_qty=remaining_qty+p_qty where batch_id=lot.batch_id;
 elsif p_action='SPLIT' then
 insert into defective_stock(product_id,batch_id,purchase_item_id,parent_defective_stock_id,created_by_staff_id,unit_cost_afn,detected_date,reason)
 values(lot.product_id,lot.batch_id,lot.purchase_item_id,p_lot,p_actor,lot.unit_cost_afn,sys_extract_utc(systimestamp),lot.reason) returning defective_stock_id into child_id;
 insert into inventory_movements(defective_stock_id,movement_type,movement_role,qty,occurred_at,created_by_staff_id,source_receipt_movement_id,event_group,idempotency_key)
 values(child_id,'IN','DEFECTIVE_SPLIT',p_qty,sys_extract_utc(systimestamp),p_actor,root_id,p_key,'IN-'||p_key);
 end if;
 log_it('DEFECTIVE_STOCK',p_lot,p_action,p_reason);
 g_actor:=null;
exception when others then g_actor:=null;rollback to lot_work;raise;
end;
 procedure reverse_event(p_actor number,p_id number,p_key varchar2,p_reason varchar2) is
 e payments%rowtype;bal number;k number;
begin
 savepoint sp_reverse_event;
 authorize_user(p_actor,2);
 select * into e from payments where payment_id=p_id for update;
 require_ok(e.event_kind in ('ACCOUNT_SETTLEMENT','CASH_LOAN','TRANSFER','ADVANCE','CASH_ADJUSTMENT') and trim(p_reason) is not null,'Use source document or salary reversal');
 for p in (select * from payments where payment_id=p_id or (e.event_kind='TRANSFER' and event_kind='TRANSFER' and event_group=e.event_group) order by account_id for update) loop
 select count(*) into k from payments d where d.source_payment_id=p.payment_id and (d.event_kind='REVERSAL' or not exists(select 1 from payments v where v.source_payment_id=d.payment_id and v.event_kind='REVERSAL'));
 require_ok(k=0,'Dependent payments exist');
 if p.counterparty_account_id is not null then
 select account_id into k from financial_account where account_id=p.counterparty_account_id for update;
 end if;
 pay(p.account_id,'REVERSAL',case p.direction when 'IN' then 'OUT' else 'IN' end,p.amount,p.exchange_rate,p_key||'-'||p.payment_id,p_reason,s=>p.sale_id,cp=>p.counterparty_account_id,src=>p.payment_id,grp=>p_key,other_amount=>p.counterparty_amount,other_rate=>p.counterparty_exchange_rate);
 if p.counterparty_account_id is not null then
 select balance into bal from v_account_balances where account_id=p.counterparty_account_id;
 require_ok(bal>=0,'Negative counterparty balance');
 end if;
 end loop;
 g_actor:=null;
exception when others then
 g_actor:=null; rollback to sp_reverse_event; raise;
end reverse_event;

 procedure reverse_document(p_actor number,p_type varchar2,p_id number,p_reason varchar2) is
 k number;cc char(3);party number;typ varchar2(40);
begin
 savepoint sp_reverse_document;
 authorize_user(p_actor,2);
 require_ok(trim(p_reason) is not null,'Reason required');
 if p_type='RETURNS' then
 select return_id into k from returns where return_id=p_id and document_status='POSTED' for update;
 select count(*) into k from returns where parent_return_id=p_id and document_status in ('DRAFT','POSTED');
 require_ok(k=0,'Reverse child returns first');
 for line in (select return_item_id from return_items where return_id=p_id order by return_item_id) loop
 for e in (select * from payments where return_item_id=line.return_item_id and event_kind<>'REVERSAL' order by payment_id desc for update) loop
 select count(*) into k from payments where source_payment_id=e.payment_id and event_kind='REVERSAL';
 if k=0 then
 select count(*) into k from payments d where source_payment_id=e.payment_id and not exists(select 1 from payments inv where inv.event_kind='REVERSAL' and inv.source_payment_id=d.payment_id);
 require_ok(k=0,'Reverse dependent payments first');
 pay(e.account_id,'REVERSAL',case e.direction when 'IN' then 'OUT' else 'IN' end,e.amount,e.exchange_rate,'REV-RET-P-'||e.payment_id,p_reason,r=>line.return_item_id,cp=>e.counterparty_account_id,src=>e.payment_id,other_amount=>e.counterparty_amount,other_rate=>e.counterparty_exchange_rate);
 if e.counterparty_account_id is not null then select balance into k from v_account_balances where account_id=e.counterparty_account_id;require_ok(k>=0,'Negative counterparty balance');end if;
 end if;
 end loop;
 for m in (select * from inventory_movements where return_item_id=line.return_item_id and reversal_of_movement_id is null order by movement_id desc) loop
 if m.batch_id is not null then
 select p.product_id into k from products p join product_batch b on b.product_id=p.product_id where b.batch_id=m.batch_id for update of p.product_id;
 if m.movement_type='IN' then
 select sum(case x.movement_type when 'IN' then x.qty else -x.qty end) into k from inventory_movements x where x.batch_id=m.batch_id and (x.movement_id=nvl(m.source_receipt_movement_id,m.movement_id) or x.source_receipt_movement_id=nvl(m.source_receipt_movement_id,m.movement_id));
 require_ok(k>=m.qty,'Insufficient original receipt balance');
 end if;
 move_stock(m.batch_id,case m.movement_type when 'IN' then 'OUT' else 'IN' end,'REVERSAL',m.qty,ri=>line.return_item_id,root_id=>nvl(m.source_receipt_movement_id,m.movement_id),issue=>m.source_sale_movement_id,rev=>m.movement_id);
 else
 select defective_stock_id into k from defective_stock where defective_stock_id=m.defective_stock_id for update;
 select sum(case movement_type when 'IN' then qty else -qty end) into k from inventory_movements where defective_stock_id=m.defective_stock_id;
 require_ok(m.movement_type='OUT' or k>=m.qty,'Dependent quarantine movement');
 insert into inventory_movements(defective_stock_id,movement_type,movement_role,qty,occurred_at,created_by_staff_id,return_item_id,source_receipt_movement_id,source_sale_movement_id,reversal_of_movement_id,idempotency_key)
 values(m.defective_stock_id,case m.movement_type when 'IN' then 'OUT' else 'IN' end,'REVERSAL',m.qty,sys_extract_utc(systimestamp),p_actor,line.return_item_id,m.source_receipt_movement_id,m.source_sale_movement_id,m.movement_id,'REV-RET-M-'||m.movement_id);
 end if;
 end loop;
 end loop;
 update returns set document_status='REVERSED' where return_id=p_id;
 log_it('RETURNS',p_id,'REASON',p_reason);g_actor:=null;return;
 elsif p_type='SALES' then
 select customer_id,cur_code into party,cc from sales where sale_id=p_id and document_status='POSTED' for update;typ:='LOAN_ON_PEOPLE';
 elsif p_type='PURCHASES' then
 select party_id,cur_code into party,cc from purchases where purchase_id=p_id and document_status='POSTED' for update;typ:='PEOPLE_LOAN_ON_SHOP';
 else raise_application_error(-20102,'Expected SALES or PURCHASES');end if;
 select count(*) into k from returns where document_status in ('DRAFT','POSTED') and ((p_type='SALES' and sale_id=p_id) or (p_type='PURCHASES' and purchase_id=p_id));
 require_ok(k=0,'Dependent returns');
 for b in (select product_id from products where product_id in (select product_id from sale_items where p_type='SALES' and sale_id=p_id union all select product_id from purchase_items where p_type='PURCHASES' and purchase_id=p_id) order by product_id for update) loop null;end loop;
 for m in (select * from inventory_movements where (movement_role='CUSTOMER_SALE' and sale_item_id in (select sale_item_id from sale_items where p_type='SALES' and sale_id=p_id)) or (movement_role='SUPPLIER_PURCHASE' and purchase_item_id in (select purchase_item_id from purchase_items where p_type='PURCHASES' and purchase_id=p_id))) loop
 if p_type='PURCHASES' then
 select count(*) into k from inventory_movements z where z.source_receipt_movement_id=m.movement_id and z.movement_role<>'REVERSAL' and not exists(select 1 from inventory_movements v where v.reversal_of_movement_id=z.movement_id);
 require_ok(k=0,'Receipt has dependent stock movements');
 end if;
 move_stock(m.batch_id,case m.movement_type when 'IN' then 'OUT' else 'IN' end,'REVERSAL',m.qty,root_id=>nvl(m.source_receipt_movement_id,m.movement_id),rev=>m.movement_id);
 end loop;
 for p in (select * from payments where event_kind='IMMEDIATE' and ((p_type='SALES' and sale_id=p_id) or (p_type='PURCHASES' and purchase_id=p_id)) for update) loop
 pay(p.account_id,'REVERSAL',case p.direction when 'IN' then 'OUT' else 'IN' end,p.amount,p.exchange_rate,'REV-DOC-'||p.payment_id,p_reason,s=>p.sale_id,b=>p.purchase_id,src=>p.payment_id);
 end loop;
 if p_type='SALES' then update sales set document_status='REVERSED' where sale_id=p_id;
 else update purchases set document_status='REVERSED' where purchase_id=p_id;end if;
 select count(*) into k from v_account_balances where account_type=typ and party_id=party and cur_code=cc and balance<0;
 require_ok(k=0,'Reverse dependent settlements first');
 log_it(p_type,p_id,'REASON',p_reason);
 g_actor:=null;
exception when others then
 g_actor:=null; rollback to sp_reverse_document; raise;
end reverse_document;

 procedure cancel_draft(p_actor number,p_type varchar2,p_id number,p_reason varchar2) is
 k number;
begin
 savepoint sp_cancel_draft;
 authorize_user(p_actor,1);
 require_ok(trim(p_reason) is not null,'Reason required');
 if p_type='SALES' then
 select sale_id into k from sales where sale_id=p_id and document_status='DRAFT' for update;
 select count(*) into k from payments p where sale_id=p_id and event_kind='ADVANCE' and not exists(select 1 from payments x where x.source_payment_id=p.payment_id and x.event_kind='REVERSAL');
 require_ok(k=0,'Resolve advances first');
 update sales set document_status='CANCELED' where sale_id=p_id;
 elsif p_type='PURCHASES' then update purchases set document_status='CANCELED' where purchase_id=p_id and document_status='DRAFT';
 elsif p_type='RETURNS' then update returns set document_status='CANCELED' where return_id=p_id and document_status='DRAFT';
 elsif p_type='STAFF_SALARIES' then select staff_id into k from staff where staff_id=p_actor and role='ADMIN';
 update staff_salaries set document_status='CANCELED' where salary_id=p_id and document_status='DRAFT';
 else raise_application_error(-20103,'Invalid draft type');end if;
 require_ok(sql%rowcount=1,'Draft not found');
 log_it(p_type,p_id,'REASON',p_reason);
 g_actor:=null;
exception when others then
 g_actor:=null; rollback to sp_cancel_draft; raise;
end cancel_draft;

end fcsms_posting;
/

show errors package body fcsms_posting
declare n number;
begin
 select count(*) into n from user_objects where object_name='FCSMS_POSTING' and object_type in ('PACKAGE','PACKAGE BODY') and status='VALID';
 if n<>2 then raise_application_error(-20501,'Package compilation failed');end if;
end;
/
CREATE OR REPLACE PACKAGE FCSMS_AUDIT
AUTHID DEFINER AS

    PROCEDURE log_change(
        p_table       VARCHAR2,
        p_record_id   NUMBER,
        p_action      VARCHAR2,
        p_old_data    CLOB,
        p_new_data    CLOB,
        p_old_status  VARCHAR2 DEFAULT NULL,
        p_new_status  VARCHAR2 DEFAULT NULL
    );

END FCSMS_AUDIT;
/

CREATE OR REPLACE PACKAGE BODY FCSMS_AUDIT AS

    PROCEDURE log_change(
        p_table       VARCHAR2,
        p_record_id   NUMBER,
        p_action      VARCHAR2,
        p_old_data    CLOB,
        p_new_data    CLOB,
        p_old_status  VARCHAR2 DEFAULT NULL,
        p_new_status  VARCHAR2 DEFAULT NULL
    ) IS
        v_staff_id    NUMBER;
        v_description CLOB;
        v_database_user VARCHAR2(128);

    BEGIN

        v_staff_id := FCSMS_POSTING.actor_id();

        v_database_user :=
            SYS_CONTEXT('USERENV', 'SESSION_USER');

        SELECT JSON_OBJECT(
            'operation' VALUE p_action,
            'database_user' VALUE v_database_user,
            'old_values' VALUE p_old_data FORMAT JSON,
            'new_values' VALUE p_new_data FORMAT JSON
            NULL ON NULL
            RETURNING CLOB
        )
        INTO v_description
        FROM dual;

        INSERT INTO AUDIT_LOG (
            staff_id,
            action_type,
            table_name,
            record_id,
            previous_status,
            new_status,
            action_date,
            description
        )
        VALUES (
            v_staff_id,
            p_action,
            UPPER(p_table),
            p_record_id,
            p_old_status,
            p_new_status,
            SYS_EXTRACT_UTC(SYSTIMESTAMP),
            v_description
        );

    END log_change;

END FCSMS_AUDIT;
/

SHOW ERRORS PACKAGE FCSMS_AUDIT;
SHOW ERRORS PACKAGE BODY FCSMS_AUDIT;
-- 06_triggers.sql
whenever sqlerror exit failure rollback
set define off
set serveroutput on
set sqlblanklines on
prompt 06_triggers
create or replace trigger trg_fc_STAFF_id
before update of staff_id on STAFF for each row

begin
 if :old.staff_id<>:new.staff_id then raise_application_error(-20201,'Immutable ID');end if;
end;
/
create or replace trigger trg_fc_PARTIES_id
before update of party_id on PARTIES for each row

begin
 if :old.party_id<>:new.party_id then raise_application_error(-20201,'Immutable ID');end if;
end;
/
create or replace trigger trg_fc_BRANDS_id
before update of brand_id on BRANDS for each row

begin
 if :old.brand_id<>:new.brand_id then raise_application_error(-20201,'Immutable ID');end if;
end;
/
create or replace trigger trg_fc_CATEGORIES_id
before update of category_id on CATEGORIES for each row

begin
 if :old.category_id<>:new.category_id then raise_application_error(-20201,'Immutable ID');end if;
end;
/
create or replace trigger trg_fc_PRODUCTS_id
before update of product_id on PRODUCTS for each row

begin
 if :old.product_id<>:new.product_id then raise_application_error(-20201,'Immutable ID');end if;
end;
/
create or replace trigger trg_fc_PURCHASES_id
before update of purchase_id on PURCHASES for each row

begin
 if :old.purchase_id<>:new.purchase_id then raise_application_error(-20201,'Immutable ID');end if;
end;
/
create or replace trigger trg_fc_PURCHASES
before insert or update or delete on PURCHASES for each row
declare v_actor number;
begin
 v_actor:=fcsms_posting.actor_id();
 if deleting then raise_application_error(-20202,'Cancel or reverse instead');end if;
 if inserting then
 if :new.document_status<>'DRAFT' then raise_application_error(-20203,'Draft required');end if;
 v_actor:=nvl(v_actor,:new.created_by_staff_id);
 elsif :old.document_status<>'DRAFT' and (updating('PURCHASE_ID') or updating('SUP_BILL_NO') or updating('PARTY_ID') or updating('CREATED_BY_STAFF_ID') or updating('PURCHASE_DATE') or updating('CUR_CODE') or updating('EXCHANGE_RATE') or updating('IDEMPOTENCY_KEY')) then raise_application_error(-20204,'Frozen document');
 end if;
 if updating and :old.document_status<>:new.document_status then
 if v_actor is null or not ((:old.document_status='DRAFT' and :new.document_status in ('POSTED','CANCELED')) or (:old.document_status='POSTED' and :new.document_status='REVERSED')) then raise_application_error(-20205,'Use posting routine');end if;
 end if;
 if inserting or :old.document_status<>:new.document_status then
 insert into audit_log(staff_id,action_type,table_name,record_id,previous_status,new_status,action_date,description)
 values(v_actor,:new.document_status,'PURCHASES',:new.purchase_id,:old.document_status,:new.document_status,sys_extract_utc(systimestamp),'Document lifecycle');
 end if;
end;
/
create or replace trigger trg_fc_PURCHASE_ITEMS_id
before update of purchase_item_id on PURCHASE_ITEMS for each row

begin
 if :old.purchase_item_id<>:new.purchase_item_id then raise_application_error(-20201,'Immutable ID');end if;
end;
/
create or replace trigger trg_fc_PRODUCT_BATCH_id
before update of batch_id on PRODUCT_BATCH for each row

begin
 if :old.batch_id<>:new.batch_id then raise_application_error(-20201,'Immutable ID');end if;
end;
/
create or replace trigger trg_fc_SALES_id
before update of sale_id on SALES for each row

begin
 if :old.sale_id<>:new.sale_id then raise_application_error(-20201,'Immutable ID');end if;
end;
/
create or replace trigger trg_fc_SALES
before insert or update or delete on SALES for each row
declare v_actor number;
begin
 v_actor:=fcsms_posting.actor_id();
 if deleting then raise_application_error(-20202,'Cancel or reverse instead');end if;
 if inserting then
 if :new.document_status<>'DRAFT' then raise_application_error(-20203,'Draft required');end if;
 v_actor:=nvl(v_actor,:new.created_by_staff_id);
 elsif :old.document_status<>'DRAFT' and (updating('SALE_ID') or updating('INVOICE_NO') or updating('CUSTOMER_ID') or updating('CREATED_BY_STAFF_ID') or updating('SALE_DATE') or updating('CUR_CODE') or updating('EXCHANGE_RATE') or updating('DISCOUNT') or updating('INVOICE_NOTE') or updating('IDEMPOTENCY_KEY')) then raise_application_error(-20204,'Frozen document');
 end if;
 if updating and :old.document_status<>:new.document_status then
 if v_actor is null or not ((:old.document_status='DRAFT' and :new.document_status in ('POSTED','CANCELED')) or (:old.document_status='POSTED' and :new.document_status='REVERSED')) then raise_application_error(-20205,'Use posting routine');end if;
 end if;
 if inserting or :old.document_status<>:new.document_status then
 insert into audit_log(staff_id,action_type,table_name,record_id,previous_status,new_status,action_date,description)
 values(v_actor,:new.document_status,'SALES',:new.sale_id,:old.document_status,:new.document_status,sys_extract_utc(systimestamp),'Document lifecycle');
 end if;
end;
/
create or replace trigger trg_fc_SALE_ITEMS_id
before update of sale_item_id on SALE_ITEMS for each row

begin
 if :old.sale_item_id<>:new.sale_item_id then raise_application_error(-20201,'Immutable ID');end if;
end;
/
create or replace trigger trg_fc_RETURNS_id
before update of return_id on RETURNS for each row

begin
 if :old.return_id<>:new.return_id then raise_application_error(-20201,'Immutable ID');end if;
end;
/
create or replace trigger trg_fc_RETURNS
before insert or update or delete on RETURNS for each row
declare v_actor number;
begin
 v_actor:=fcsms_posting.actor_id();
 if deleting then raise_application_error(-20202,'Cancel or reverse instead');end if;
 if inserting then
 if :new.document_status<>'DRAFT' then raise_application_error(-20203,'Draft required');end if;
 v_actor:=nvl(v_actor,:new.staff_id);
 elsif :old.document_status<>'DRAFT' and (updating('RETURN_ID') or updating('PARENT_RETURN_ID') or updating('RETURN_TYPE') or updating('RETURN_DIRECTION') or updating('SALE_ID') or updating('PARTY_ID') or updating('PURCHASE_ID') or updating('STAFF_ID') or updating('RETURN_DATE') or updating('RESOLUTION_TYPE') or updating('CUR_CODE') or updating('EXCHANGE_RATE') or updating('NOTES') or updating('IDEMPOTENCY_KEY')) then raise_application_error(-20204,'Frozen document');
 end if;
 if updating and :old.document_status<>:new.document_status then
 if v_actor is null or not ((:old.document_status='DRAFT' and :new.document_status in ('POSTED','CANCELED')) or (:old.document_status='POSTED' and :new.document_status='REVERSED')) then raise_application_error(-20205,'Use posting routine');end if;
 end if;
 if inserting or :old.document_status<>:new.document_status then
 insert into audit_log(staff_id,action_type,table_name,record_id,previous_status,new_status,action_date,description)
 values(v_actor,:new.document_status,'RETURNS',:new.return_id,:old.document_status,:new.document_status,sys_extract_utc(systimestamp),'Document lifecycle');
 end if;
end;
/
create or replace trigger trg_fc_RETURN_ITEMS_id
before update of return_item_id on RETURN_ITEMS for each row

begin
 if :old.return_item_id<>:new.return_item_id then raise_application_error(-20201,'Immutable ID');end if;
end;
/
create or replace trigger trg_fc_DEFECTIVE_STOCK_id
before update of defective_stock_id on DEFECTIVE_STOCK for each row

begin
 if :old.defective_stock_id<>:new.defective_stock_id then raise_application_error(-20201,'Immutable ID');end if;
end;
/
create or replace trigger trg_fc_INVENTORY_MOVEMENTS
before update or delete on INVENTORY_MOVEMENTS for each row

begin
 raise_application_error(-20200,'Append only. Use a compensating event');
end;
/
create or replace trigger trg_fc_FINANCIAL_ACCOUNT_id
before update of account_id on FINANCIAL_ACCOUNT for each row

begin
 if :old.account_id<>:new.account_id then raise_application_error(-20201,'Immutable ID');end if;
end;
/
create or replace trigger trg_fc_PAYMENTS
before update or delete on PAYMENTS for each row

begin
 raise_application_error(-20200,'Append only. Use a compensating event');
end;
/
create or replace trigger trg_fc_EXPENSES
before update or delete on EXPENSES for each row

begin
 raise_application_error(-20200,'Append only. Use a compensating event');
end;
/
create or replace trigger trg_fc_STAFF_SALARIES_id
before update of salary_id on STAFF_SALARIES for each row

begin
 if :old.salary_id<>:new.salary_id then raise_application_error(-20201,'Immutable ID');end if;
end;
/
create or replace trigger trg_fc_STAFF_SALARIES
before insert or update or delete on STAFF_SALARIES for each row
declare v_actor number;
begin
 v_actor:=fcsms_posting.actor_id();
 if deleting then raise_application_error(-20202,'Cancel or reverse instead');end if;
 if inserting then
 if :new.document_status<>'DRAFT' then raise_application_error(-20203,'Draft required');end if;
 v_actor:=nvl(v_actor,:new.created_by_staff_id);
 elsif :old.document_status<>'DRAFT' and (updating('SALARY_ID') or updating('STAFF_ID') or updating('SALARY_MONTH') or updating('BASE_SALARY') or updating('BONUS') or updating('DEDUCTION') or updating('DUE_DATE') or updating('CREATED_BY_STAFF_ID') or updating('NOTES') or updating('IDEMPOTENCY_KEY')) then raise_application_error(-20204,'Frozen document');
 end if;
 if updating and :old.document_status<>:new.document_status then
 if v_actor is null or not ((:old.document_status='DRAFT' and :new.document_status in ('POSTED','CANCELED')) or (:old.document_status='POSTED' and :new.document_status='REVERSED')) then raise_application_error(-20205,'Use posting routine');end if;
 end if;
 if inserting or :old.document_status<>:new.document_status then
 insert into audit_log(staff_id,action_type,table_name,record_id,previous_status,new_status,action_date,description)
 values(v_actor,:new.document_status,'STAFF_SALARIES',:new.salary_id,:old.document_status,:new.document_status,sys_extract_utc(systimestamp),'Document lifecycle');
 end if;
end;
/
create or replace trigger trg_fc_AUDIT_LOG
before update or delete on AUDIT_LOG for each row

begin
 raise_application_error(-20200,'Append only. Use a compensating event');
end;
/
create or replace trigger trg_fc_SALE_ITEMS
before insert or update or delete on SALE_ITEMS for each row
declare st varchar2(40);
begin
 if updating and :old.sale_id<>:new.sale_id then raise_application_error(-20206,'Cannot move line');end if;
 select document_status into st from SALES where sale_id=nvl(:new.sale_id,:old.sale_id) for update;
 if st<>'DRAFT' then raise_application_error(-20207,'Frozen lines');end if;
end;
/
create or replace trigger trg_fc_PURCHASE_ITEMS
before insert or update or delete on PURCHASE_ITEMS for each row
declare st varchar2(40);
begin
 if updating and :old.purchase_id<>:new.purchase_id then raise_application_error(-20206,'Cannot move line');end if;
 select document_status into st from PURCHASES where purchase_id=nvl(:new.purchase_id,:old.purchase_id) for update;
 if st<>'DRAFT' then raise_application_error(-20207,'Frozen lines');end if;
end;
/
create or replace trigger trg_fc_RETURN_ITEMS
before insert or update or delete on RETURN_ITEMS for each row
declare st varchar2(40);
begin
 if updating and :old.return_id<>:new.return_id then raise_application_error(-20206,'Cannot move line');end if;
 select document_status into st from RETURNS where return_id=nvl(:new.return_id,:old.return_id) for update;
 if st<>'DRAFT' then raise_application_error(-20207,'Frozen lines');end if;
end;
/
create or replace trigger trg_fc_bill
before insert or update of sup_bill_no on purchases for each row

begin
 :new.sup_bill_no:=trim(:new.sup_bill_no);
end;
/
create or replace trigger trg_fc_currency
before update of cur_code,account_type,account_purpose,party_id on financial_account for each row

begin
 if :old.cur_code<>:new.cur_code or :old.account_type<>:new.account_type or :old.account_purpose<>:new.account_purpose or nvl(:old.party_id,-1)<>nvl(:new.party_id,-1) then raise_application_error(-20208,'Account identity frozen');end if;
end;
/
create or replace trigger trg_fc_staff_party
before insert or update of party_id on staff for each row
declare k number;
begin
 if :new.party_id is not null then select party_id into k from parties where party_id=:new.party_id and party_type='CUSTOMER';end if;
 if updating and nvl(:old.party_id,-1)<>nvl(:new.party_id,-1) then
 select count(*) into k from staff_salaries s join payments p on p.salary_id=s.salary_id where s.staff_id=:old.staff_id and p.event_kind='SALARY_OFFSET';
 if k>0 then raise_application_error(-20209,'Employee link used by offset');end if;end if;
end;
/
create or replace trigger trg_fc_party_type
before update of party_type on parties for each row
declare k number;
begin
 if :old.party_type<>:new.party_type then select count(*) into k from staff where party_id=:old.party_id; if k>0 then raise_application_error(-20210,'Linked employee');end if;end if;
end;
/

-- verify.sql
whenever sqlerror exit failure rollback
set define off
set serveroutput on
set sqlblanklines on
prompt verify
select name,type,line,position,text from user_errors where name in ('STAFF','PARTIES','BRANDS','CATEGORIES','PRODUCTS','PURCHASES','PURCHASE_ITEMS','PRODUCT_BATCH','SALES','SALE_ITEMS','RETURNS','RETURN_ITEMS','DEFECTIVE_STOCK','INVENTORY_MOVEMENTS','FINANCIAL_ACCOUNT','PAYMENTS','EXPENSES','STAFF_SALARIES','AUDIT_LOG','V_PRODUCT_INVENTORY','V_ACCOUNT_BALANCES','V_EXPENSE_SNAPSHOT','V_DAILY_OPERATIONS_SUMMARY','V_REPAIR_TICKETS_SUMMARY','V_SERVICE_REVENUE_SUMMARY','V_RESOLUTION','V_STAFF_SALARY_SUMMARY','FN_CONVERT_TO_AFN','FN_GET_WARRANTY_STATUS','FCSMS_POSTING','TRG_FC_STAFF_ID','TRG_FC_PARTIES_ID','TRG_FC_BRANDS_ID','TRG_FC_CATEGORIES_ID','TRG_FC_PRODUCTS_ID','TRG_FC_PURCHASES_ID','TRG_FC_PURCHASES','TRG_FC_PURCHASE_ITEMS_ID','TRG_FC_PRODUCT_BATCH_ID','TRG_FC_SALES_ID','TRG_FC_SALES','TRG_FC_SALE_ITEMS_ID','TRG_FC_RETURNS_ID','TRG_FC_RETURNS','TRG_FC_RETURN_ITEMS_ID','TRG_FC_DEFECTIVE_STOCK_ID','TRG_FC_INVENTORY_MOVEMENTS','TRG_FC_FINANCIAL_ACCOUNT_ID','TRG_FC_PAYMENTS','TRG_FC_EXPENSES','TRG_FC_STAFF_SALARIES_ID','TRG_FC_STAFF_SALARIES','TRG_FC_AUDIT_LOG','TRG_FC_SALE_ITEMS','TRG_FC_PURCHASE_ITEMS','TRG_FC_RETURN_ITEMS','TRG_FC_BILL','TRG_FC_CURRENCY','TRG_FC_STAFF_PARTY','TRG_FC_PARTY_TYPE') and attribute='ERROR' order by name,sequence;
declare n number;
begin
 select count(*) into n from user_objects where object_name in ('STAFF','PARTIES','BRANDS','CATEGORIES','PRODUCTS','PURCHASES','PURCHASE_ITEMS','PRODUCT_BATCH','SALES','SALE_ITEMS','RETURNS','RETURN_ITEMS','DEFECTIVE_STOCK','INVENTORY_MOVEMENTS','FINANCIAL_ACCOUNT','PAYMENTS','EXPENSES','STAFF_SALARIES','AUDIT_LOG','V_PRODUCT_INVENTORY','V_ACCOUNT_BALANCES','V_EXPENSE_SNAPSHOT','V_DAILY_OPERATIONS_SUMMARY','V_REPAIR_TICKETS_SUMMARY','V_SERVICE_REVENUE_SUMMARY','V_RESOLUTION','V_STAFF_SALARY_SUMMARY','FN_CONVERT_TO_AFN','FN_GET_WARRANTY_STATUS','FCSMS_POSTING','TRG_FC_STAFF_ID','TRG_FC_PARTIES_ID','TRG_FC_BRANDS_ID','TRG_FC_CATEGORIES_ID','TRG_FC_PRODUCTS_ID','TRG_FC_PURCHASES_ID','TRG_FC_PURCHASES','TRG_FC_PURCHASE_ITEMS_ID','TRG_FC_PRODUCT_BATCH_ID','TRG_FC_SALES_ID','TRG_FC_SALES','TRG_FC_SALE_ITEMS_ID','TRG_FC_RETURNS_ID','TRG_FC_RETURNS','TRG_FC_RETURN_ITEMS_ID','TRG_FC_DEFECTIVE_STOCK_ID','TRG_FC_INVENTORY_MOVEMENTS','TRG_FC_FINANCIAL_ACCOUNT_ID','TRG_FC_PAYMENTS','TRG_FC_EXPENSES','TRG_FC_STAFF_SALARIES_ID','TRG_FC_STAFF_SALARIES','TRG_FC_AUDIT_LOG','TRG_FC_SALE_ITEMS','TRG_FC_PURCHASE_ITEMS','TRG_FC_RETURN_ITEMS','TRG_FC_BILL','TRG_FC_CURRENCY','TRG_FC_STAFF_PARTY','TRG_FC_PARTY_TYPE') and status='VALID' and object_type in ('TABLE','VIEW','PACKAGE','PACKAGE BODY','FUNCTION','TRIGGER');
 if n<>61 then raise_application_error(-20300,'Missing or invalid FCSMS object. Inspect USER_ERRORS');end if;
 select count(*) into n from user_constraints where constraint_name in (
'FC_STAFF_000',
'FC_STAFF_002',
'FC_STAFF_003',
'FC_PARTIES_006',
'FC_PARTIES_007',
'FC_BRANDS_009',
'FC_CATEGORIES_011',
'FC_PRODUCTS_015',
'FC_PRODUCTS_016',
'FC_PRODUCTS_017',
'FC_PRODUCTS_018',
'FC_PURCHASES_021',
'FC_PURCHASES_022',
'FC_PURCHASES_023',
'FC_PURCHASES_024',
'FC_PURCHASE_ITEMS_028',
'FC_PURCHASE_ITEMS_029',
'FC_PURCHASE_ITEMS_030',
'FC_PURCHASE_ITEMS_031',
'FC_PURCHASE_ITEMS_032',
'FC_PRODUCT_BATCH_034',
'FC_PRODUCT_BATCH_035',
'FC_PRODUCT_BATCH_036',
'FC_SALES_040',
'FC_SALES_041',
'FC_SALES_042',
'FC_SALES_043',
'FC_SALES_044',
'FC_SALE_ITEMS_048',
'FC_SALE_ITEMS_049',
'FC_SALE_ITEMS_050',
'FC_SALE_ITEMS_051',
'FC_SALE_ITEMS_052',
'FC_RETURNS_054',
'FC_RETURNS_055',
'FC_RETURNS_060',
'FC_RETURNS_061',
'FC_RETURNS_062',
'FC_RETURNS_063',
'FC_RETURNS_064',
'FC_RETURN_ITEMS_071',
'FC_RETURN_ITEMS_072',
'FC_RETURN_ITEMS_073',
'FC_RETURN_ITEMS_075',
'FC_RETURN_ITEMS_076',
'FC_RETURN_ITEMS_077',
'FC_RETURN_ITEMS_078',
'FC_DEFECTIVE_STOCK_085',
'FC_DEFECTIVE_STOCK_086',
'FC_INVENTORY_MOVEMENTS_089',
'FC_INVENTORY_MOVEMENTS_090',
'FC_INVENTORY_MOVEMENTS_091',
'FC_FINANCIAL_ACCOUNT_101',
'FC_FINANCIAL_ACCOUNT_103',
'FC_FINANCIAL_ACCOUNT_104',
'FC_FINANCIAL_ACCOUNT_105',
'FC_FINANCIAL_ACCOUNT_106',
'FC_PAYMENTS_110',
'FC_PAYMENTS_111',
'FC_PAYMENTS_112',
'FC_PAYMENTS_113',
'FC_PAYMENTS_114',
'FC_PAYMENTS_115',
'FC_PAYMENTS_121',
'FC_EXPENSES_125',
'FC_EXPENSES_126',
'FC_EXPENSES_127',
'FC_STAFF_SALARIES_133',
'FC_STAFF_SALARIES_134',
'FC_STAFF_SALARIES_135',
'FC_STAFF_139',
'FC_CATEGORIES_140',
'FC_PURCHASES_141',
'FC_PURCHASE_ITEMS_142',
'FC_PRODUCT_BATCH_143',
'FC_SALES_144',
'FC_SALE_ITEMS_145',
'FC_RETURNS_146',
'FC_RETURN_ITEMS_147',
'FC_RETURN_ITEMS_148',
'FC_DEFECTIVE_STOCK_149',
'FC_INVENTORY_MOVEMENTS_150',
'FC_INVENTORY_MOVEMENTS_151',
'FC_INVENTORY_MOVEMENTS_152',
'FC_FINANCIAL_ACCOUNT_153',
'FC_PAYMENTS_154',
'FC_PAYMENTS_155',
'FC_PAYMENTS_156',
'FC_PAYMENTS_157',
'FC_PAYMENTS_158',
'FC_PAYMENTS_159',
'FC_EXPENSES_160',
'FC_STAFF_SALARIES_161',
'FC_STAFF_SALARIES_162'
) and table_name in ('STAFF','PARTIES','BRANDS','CATEGORIES','PRODUCTS','PURCHASES','PURCHASE_ITEMS','PRODUCT_BATCH','SALES','SALE_ITEMS','RETURNS','RETURN_ITEMS','DEFECTIVE_STOCK','INVENTORY_MOVEMENTS','FINANCIAL_ACCOUNT','PAYMENTS','EXPENSES','STAFF_SALARIES','AUDIT_LOG') and status='ENABLED' and validated='VALIDATED';
 if n<>94 then raise_application_error(-20301,'Verify constraint deployment');end if;
 select count(*) into n from user_constraints where table_name in ('STAFF','PARTIES','BRANDS','CATEGORIES','PRODUCTS','PURCHASES','PURCHASE_ITEMS','PRODUCT_BATCH','SALES','SALE_ITEMS','RETURNS','RETURN_ITEMS','DEFECTIVE_STOCK','INVENTORY_MOVEMENTS','FINANCIAL_ACCOUNT','PAYMENTS','EXPENSES','STAFF_SALARIES','AUDIT_LOG') and constraint_type in ('R','U') and status='ENABLED' and validated='VALIDATED';
 if n<69 then raise_application_error(-20302,'Missing keys');end if;
 dbms_output.put_line('PASS: 19 tables, eight views, helpers, posting package, triggers and named constraints');
end;
/
select b.batch_id,b.remaining_qty,nvl(m.qty,0) ledger_qty from product_batch b left join (select batch_id,sum(case movement_type when 'IN' then qty else -qty end) qty from inventory_movements group by batch_id) m on m.batch_id=b.batch_id where b.remaining_qty<>nvl(m.qty,0);
select account_id,balance from v_account_balances where balance<0;
select salary_id,remaining_amount from v_staff_salary_summary where remaining_amount<0;
select fn_convert_to_afn(2,70) expected_140,fn_get_warranty_status(date '2026-01-01',date '2026-01-02') expected_expired from dual;

