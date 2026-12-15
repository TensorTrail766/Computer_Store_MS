-- FCSMS V1.0 candidate | Oracle 19c | clean development schema only
whenever sqlerror exit failure rollback
set define off
set serveroutput on
set sqlblanklines on
prompt 01_tables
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
declare
 procedure add_table(t varchar2,ddl varchar2) is n number;
 begin
 select count(*) into n from user_tables where table_name=t;
 if n=0 then execute immediate ddl; dbms_output.put_line('Created '||t); end if;
 end;
begin
 add_table('STAFF',q'~CREATE TABLE STAFF (
    staff_id                       NUMBER(19,0) GENERATED BY DEFAULT AS IDENTITY,
    full_name                      VARCHAR2(200 CHAR) NOT NULL,
    phone                          VARCHAR2(40 CHAR),
    address                        VARCHAR2(400 CHAR),
    position                       VARCHAR2(100 CHAR),
    salary                         NUMBER(19,2),
    hire_date                      DATE NOT NULL,
    username                       VARCHAR2(80 CHAR),
    password_hash                  VARCHAR2(512 CHAR),
    role                           VARCHAR2(40 CHAR) NOT NULL,
    is_active                      NUMBER(1) NOT NULL,
    party_id                       NUMBER(19,0),
    CONSTRAINT pk_staff PRIMARY KEY (staff_id)
)~');
 add_table('PARTIES',q'~CREATE TABLE PARTIES (
    party_id                       NUMBER(19,0) GENERATED BY DEFAULT AS IDENTITY,
    party_name                     VARCHAR2(200 CHAR) NOT NULL,
    phone                          VARCHAR2(40 CHAR),
    email                          VARCHAR2(254 CHAR),
    address                        VARCHAR2(400 CHAR),
    party_type                     VARCHAR2(40 CHAR) NOT NULL,
    is_active                      NUMBER(1) NOT NULL,
    CONSTRAINT pk_parties PRIMARY KEY (party_id)
)~');
 add_table('BRANDS',q'~CREATE TABLE BRANDS (
    brand_id                       NUMBER(19,0) GENERATED BY DEFAULT AS IDENTITY,
    brand_name                     VARCHAR2(100 CHAR) NOT NULL,
    is_active                      NUMBER(1) NOT NULL,
    CONSTRAINT pk_brands PRIMARY KEY (brand_id)
)~');
 add_table('CATEGORIES',q'~CREATE TABLE CATEGORIES (
    category_id                    NUMBER(19,0) GENERATED BY DEFAULT AS IDENTITY,
    category_name                  VARCHAR2(100 CHAR) NOT NULL,
    parent_category_id             NUMBER(19,0),
    description                    CLOB,
    is_active                      NUMBER(1) NOT NULL,
    CONSTRAINT pk_categories PRIMARY KEY (category_id)
)~');
 add_table('PRODUCTS',q'~CREATE TABLE PRODUCTS (
    product_id                     NUMBER(19,0) GENERATED BY DEFAULT AS IDENTITY,
    sku                            VARCHAR2(80 CHAR) NOT NULL,
    product_name                   VARCHAR2(200 CHAR) NOT NULL,
    category_id                    NUMBER(19,0) NOT NULL,
    brand_id                       NUMBER(19,0),
    model                          VARCHAR2(100 CHAR),
    specification                  VARCHAR2(400),
    unit_of_measure                VARCHAR2(40 CHAR) NOT NULL,
    selling_price_afn              NUMBER(19,2) NOT NULL,
    reorder_level                  NUMBER(10,2) NOT NULL,
    is_active                      NUMBER(1) NOT NULL,
    CONSTRAINT pk_products PRIMARY KEY (product_id)
)~');
 add_table('PURCHASES',q'~CREATE TABLE PURCHASES (
    purchase_id                    NUMBER(19,0) GENERATED BY DEFAULT AS IDENTITY,
    sup_bill_no                    VARCHAR2(80 CHAR),
    party_id                       NUMBER(19,0) NOT NULL,
    created_by_staff_id            NUMBER(19,0) NOT NULL,
    purchase_date                  DATE NOT NULL,
    cur_code                       CHAR(3) NOT NULL,
    exchange_rate                  NUMBER(18,8) NOT NULL,
    document_status                VARCHAR2(40 CHAR) NOT NULL,
    idempotency_key                VARCHAR2(100 CHAR) NOT NULL,
    CONSTRAINT pk_purchases PRIMARY KEY (purchase_id)
)~');
 add_table('PURCHASE_ITEMS',q'~CREATE TABLE PURCHASE_ITEMS (
    purchase_item_id               NUMBER(19,0) GENERATED BY DEFAULT AS IDENTITY,
    purchase_id                    NUMBER(19,0) NOT NULL,
    product_id                     NUMBER(19,0) NOT NULL,
    qty                            NUMBER(10,2) NOT NULL,
    unit_cost                      NUMBER(19,2) NOT NULL,
    supplier_warranty_duration     NUMBER(5,0),
    supplier_warranty_unit         VARCHAR2(10 CHAR),
    unit_of_measure                VARCHAR2(50 CHAR) NOT NULL,
    CONSTRAINT pk_purchase_items PRIMARY KEY (purchase_item_id)
)~');
 add_table('PRODUCT_BATCH',q'~CREATE TABLE PRODUCT_BATCH (
    batch_id                       NUMBER(19,0) GENERATED BY DEFAULT AS IDENTITY,
    product_id                     NUMBER(19,0) NOT NULL,
    is_opening_stock               NUMBER(1) NOT NULL,
    init_qty                       NUMBER(10,2) NOT NULL,
    remaining_qty                  NUMBER(10,2) NOT NULL,
    unit_cost_afn                  NUMBER(19,2) NOT NULL,
    received_at                    TIMESTAMP(6) NOT NULL,
    CONSTRAINT pk_product_batch PRIMARY KEY (batch_id)
)~');
 add_table('SALES',q'~CREATE TABLE SALES (
    sale_id                        NUMBER(19,0) GENERATED BY DEFAULT AS IDENTITY,
    invoice_no                     VARCHAR2(80 CHAR),
    customer_id                    NUMBER(19,0),
    created_by_staff_id            NUMBER(19,0) NOT NULL,
    sale_date                      DATE NOT NULL,
    cur_code                       CHAR(3) NOT NULL,
    exchange_rate                  NUMBER(18,8) NOT NULL,
    discount                       NUMBER(19,2) NOT NULL,
    invoice_note                   VARCHAR2(255),
    document_status                VARCHAR2(40 CHAR) NOT NULL,
    idempotency_key                VARCHAR2(100 CHAR) NOT NULL,
    CONSTRAINT pk_sales PRIMARY KEY (sale_id)
)~');
 add_table('SALE_ITEMS',q'~CREATE TABLE SALE_ITEMS (
    sale_item_id                   NUMBER(19,0) GENERATED BY DEFAULT AS IDENTITY,
    sale_id                        NUMBER(19,0) NOT NULL,
    product_id                     NUMBER(19,0) NOT NULL,
    qty                            NUMBER(10,2) NOT NULL,
    unit_price                     NUMBER(19,2) NOT NULL,
    discount                       NUMBER(19,2) NOT NULL,
    warranty_duration              NUMBER(5,0),
    warranty_unit                  VARCHAR2(10 CHAR),
    serial_note                    VARCHAR2(400 CHAR),
    CONSTRAINT pk_sale_items PRIMARY KEY (sale_item_id)
)~');
 add_table('RETURNS',q'~CREATE TABLE RETURNS (
    return_id                      NUMBER(19,0) GENERATED BY DEFAULT AS IDENTITY,
    parent_return_id               NUMBER(19,0),
    return_type                    VARCHAR2(40 CHAR) NOT NULL,
    return_direction               VARCHAR2(40 CHAR) NOT NULL,
    sale_id                        NUMBER(19,0),
    party_id                       NUMBER(19,0),
    purchase_id                    NUMBER(19,0),
    staff_id                       NUMBER(19,0) NOT NULL,
    return_date                    DATE NOT NULL,
    resolution_type                VARCHAR2(40 CHAR) NOT NULL,
    cur_code                       CHAR(3) NOT NULL,
    exchange_rate                  NUMBER(18,8) NOT NULL,
    document_status                VARCHAR2(40 CHAR) NOT NULL,
    notes                          CLOB,
    idempotency_key                VARCHAR2(100 CHAR) NOT NULL,
    CONSTRAINT pk_returns PRIMARY KEY (return_id)
)~');
 add_table('RETURN_ITEMS',q'~CREATE TABLE RETURN_ITEMS (
    return_item_id                 NUMBER(19,0) GENERATED BY DEFAULT AS IDENTITY,
    return_id                      NUMBER(19,0) NOT NULL,
    parent_return_item_id          NUMBER(19,0),
    sale_item_id                   NUMBER(19,0),
    purchase_item_id               NUMBER(19,0),
    defective_stock_id             NUMBER(19,0),
    qty                            NUMBER(10,2) NOT NULL,
    condition_status               VARCHAR2(40 CHAR) NOT NULL,
    unit_value                     NUMBER(19,2) NOT NULL,
    product_id                     NUMBER(19,0),
    replacement_warranty_duration  NUMBER(5,0),
    replacement_warranty_unit      VARCHAR2(10 CHAR),
    warranty_policy                VARCHAR2(10 CHAR),
    reason                         VARCHAR2(40 CHAR),
    CONSTRAINT pk_return_items PRIMARY KEY (return_item_id)
)~');
 add_table('DEFECTIVE_STOCK',q'~CREATE TABLE DEFECTIVE_STOCK (
    defective_stock_id             NUMBER(19,0) GENERATED BY DEFAULT AS IDENTITY,
    product_id                     NUMBER(19,0) NOT NULL,
    batch_id                       NUMBER(19,0),
    purchase_item_id               NUMBER(19,0),
    return_item_id                 NUMBER(19,0),
    parent_defective_stock_id      NUMBER(19,0),
    created_by_staff_id            NUMBER(19,0) NOT NULL,
    unit_cost_afn                  NUMBER(19,2) NOT NULL,
    detected_date                  TIMESTAMP(6) NOT NULL,
    reason                         VARCHAR2(40 CHAR),
    CONSTRAINT pk_defective_stock PRIMARY KEY (defective_stock_id)
)~');
 add_table('INVENTORY_MOVEMENTS',q'~CREATE TABLE INVENTORY_MOVEMENTS (
    movement_id                    NUMBER(19,0) GENERATED BY DEFAULT AS IDENTITY,
    batch_id                       NUMBER(19,0),
    defective_stock_id             NUMBER(19,0),
    movement_type                  VARCHAR2(40 CHAR) NOT NULL,
    movement_role                  VARCHAR2(40 CHAR) NOT NULL,
    qty                            NUMBER(10,2) NOT NULL,
    occurred_at                    TIMESTAMP(6) NOT NULL,
    created_by_staff_id            NUMBER(19,0) NOT NULL,
    purchase_item_id               NUMBER(19,0),
    sale_item_id                   NUMBER(19,0),
    return_item_id                 NUMBER(19,0),
    source_receipt_movement_id     NUMBER(19,0),
    source_sale_movement_id        NUMBER(19,0),
    reversal_of_movement_id        NUMBER(19,0),
    event_group                    VARCHAR2(100 CHAR),
    adjustment_reference           VARCHAR2(200 CHAR),
    idempotency_key                VARCHAR2(100 CHAR) NOT NULL,
    CONSTRAINT pk_inventory_movements PRIMARY KEY (movement_id)
)~');
 add_table('FINANCIAL_ACCOUNT',q'~CREATE TABLE FINANCIAL_ACCOUNT (
    account_id                     NUMBER(19,0) GENERATED BY DEFAULT AS IDENTITY,
    account_code                   VARCHAR2(80 CHAR) NOT NULL,
    account_name                   VARCHAR2(200 CHAR) NOT NULL,
    account_type                   VARCHAR2(40 CHAR) NOT NULL,
    party_id                       NUMBER(19,0),
    holder_name                    VARCHAR2(200 CHAR),
    cur_code                       CHAR(3) NOT NULL,
    opening_balance                NUMBER(19,2) NOT NULL,
    opening_at                     TIMESTAMP(6) NOT NULL,
    account_purpose                VARCHAR2(40 CHAR) NOT NULL,
    status                         NUMBER(1) NOT NULL,
    created_at                     TIMESTAMP(6) NOT NULL,
    CONSTRAINT pk_financial_account PRIMARY KEY (account_id)
)~');
 add_table('PAYMENTS',q'~CREATE TABLE PAYMENTS (
    payment_id                     NUMBER(19,0) GENERATED BY DEFAULT AS IDENTITY,
    receipt_no                     VARCHAR2(80 CHAR) NOT NULL,
    account_id                     NUMBER(19,0) NOT NULL,
    counterparty_account_id        NUMBER(19,0),
    event_kind                     VARCHAR2(40 CHAR) NOT NULL,
    direction                      VARCHAR2(40 CHAR) NOT NULL,
    amount                         NUMBER(19,2) NOT NULL,
    exchange_rate                  NUMBER(18,8) NOT NULL,
    counterparty_amount            NUMBER(19,2),
    counterparty_exchange_rate     NUMBER(18,8),
    sale_id                        NUMBER(19,0),
    purchase_id                    NUMBER(19,0),
    return_item_id                 NUMBER(19,0),
    source_payment_id              NUMBER(19,0),
    event_group                    VARCHAR2(100 CHAR),
    payment_date                   TIMESTAMP(6) NOT NULL,
    created_by_staff_id            NUMBER(19,0) NOT NULL,
    counted_cash_amount            NUMBER(19,2),
    description                    VARCHAR2(500 CHAR) NOT NULL,
    idempotency_key                VARCHAR2(100 CHAR) NOT NULL,
    salary_id                      NUMBER(19,0),
    CONSTRAINT pk_payments PRIMARY KEY (payment_id)
)~');
 add_table('EXPENSES',q'~CREATE TABLE EXPENSES (
    expense_id                     NUMBER(19,0) GENERATED BY DEFAULT AS IDENTITY,
    account_id                     NUMBER(19,0) NOT NULL,
    expense_category               VARCHAR2(40 CHAR) NOT NULL,
    title                          VARCHAR2(200 CHAR) NOT NULL,
    amount                         NUMBER(19,2) NOT NULL,
    exchange_rate                  NUMBER(18,3) NOT NULL,
    expense_date                   TIMESTAMP(6) NOT NULL,
    created_by_staff_id            NUMBER(19,0) NOT NULL,
    reversal_of_expense_id         NUMBER(19,0),
    description                    VARCHAR2(255),
    idempotency_key                VARCHAR2(100 CHAR) NOT NULL,
    salary_id                      NUMBER(19,0),
    CONSTRAINT pk_expenses PRIMARY KEY (expense_id)
)~');
 add_table('STAFF_SALARIES',q'~CREATE TABLE STAFF_SALARIES (
    salary_id                      NUMBER(19,0) GENERATED BY DEFAULT AS IDENTITY,
    staff_id                       NUMBER(19,0) NOT NULL,
    salary_month                   DATE NOT NULL,
    base_salary                    NUMBER(19,2) NOT NULL,
    bonus                          NUMBER(19,2) DEFAULT 0 NOT NULL,
    deduction                      NUMBER(19,2) DEFAULT 0 NOT NULL,
    due_date                       DATE NOT NULL,
    document_status                VARCHAR2(20 CHAR) DEFAULT 'DRAFT' NOT NULL,
    created_by_staff_id            NUMBER(19,0) NOT NULL,
    notes                          VARCHAR2(500 CHAR),
    idempotency_key                VARCHAR2(100 CHAR) NOT NULL,
    CONSTRAINT pk_staff_salaries PRIMARY KEY (salary_id)
)~');
 add_table('AUDIT_LOG',q'~CREATE TABLE AUDIT_LOG (
    audit_id                       NUMBER(19,0) GENERATED BY DEFAULT AS IDENTITY,
    staff_id                       NUMBER(19,0),
    action_type                    VARCHAR2(80 CHAR) NOT NULL,
    table_name                     VARCHAR2(128 CHAR) NOT NULL,
    record_id                      NUMBER(19,0),
    previous_status                VARCHAR2(40 CHAR),
    new_status                     VARCHAR2(40 CHAR),
    action_date                    TIMESTAMP(6) NOT NULL,
    description                    CLOB NOT NULL,
    CONSTRAINT pk_audit_log PRIMARY KEY (audit_id)
)~');
end;
/

