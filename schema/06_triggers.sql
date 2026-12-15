-- FCSMS V1.0 candidate | Oracle 19c | clean development schema only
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
begin
 if :new.party_id is not null then raise_application_error(-20233,'Employee customer linkage is outside V1.0'); end if;
end;
/
-- Remove obsolete employee-link trigger from a copied legacy schema (no row deletion).
declare n number;
begin
 select count(*) into n from user_triggers where trigger_name='TRG_FC_PARTY_TYPE';
 if n>0 then execute immediate 'drop trigger trg_fc_party_type'; end if;
end;
/


-- V1.0 scope guards; existing immutable-event triggers remain in place.
create or replace trigger trg_fc_v1_category_depth
after insert or update of parent_category_id on categories
declare n number;
begin
 select count(*) into n from categories c join categories p on p.category_id=c.parent_category_id where p.parent_category_id is not null;
 if n>0 then raise_application_error(-20230,'Only category and subcategory levels are allowed'); end if;
end;
/
create or replace trigger trg_fc_v1_payment_scope
before insert on payments for each row
declare a char(3); b char(3);
begin
 if :new.event_kind='SALARY_OFFSET' or :new.salary_id is not null then
  raise_application_error(-20231,'Salary offset is outside V1.0');
 end if;
 if :new.counterparty_account_id is not null then
  select cur_code into a from financial_account where account_id=:new.account_id;
  select cur_code into b from financial_account where account_id=:new.counterparty_account_id;
  if a<>b or nvl(:new.counterparty_amount,-1)<>:new.amount or nvl(:new.counterparty_exchange_rate,-1)<>:new.exchange_rate then
   raise_application_error(-20232,'Counterparty currency or snapshot mismatch');
  end if;
 end if;
end;
/
create or replace trigger trg_fc_v1_no_delete_staff
before delete on STAFF
begin
 raise_application_error(-20234,'Hard deletion is disabled in V1.0');
end;
/
create or replace trigger trg_fc_v1_no_delete_parties
before delete on PARTIES
begin
 raise_application_error(-20234,'Hard deletion is disabled in V1.0');
end;
/
create or replace trigger trg_fc_v1_no_delete_brands
before delete on BRANDS
begin
 raise_application_error(-20234,'Hard deletion is disabled in V1.0');
end;
/
create or replace trigger trg_fc_v1_no_delete_categories
before delete on CATEGORIES
begin
 raise_application_error(-20234,'Hard deletion is disabled in V1.0');
end;
/
create or replace trigger trg_fc_v1_no_delete_products
before delete on PRODUCTS
begin
 raise_application_error(-20234,'Hard deletion is disabled in V1.0');
end;
/
create or replace trigger trg_fc_v1_no_delete_financial_account
before delete on FINANCIAL_ACCOUNT
begin
 raise_application_error(-20234,'Hard deletion is disabled in V1.0');
end;
/
create or replace trigger trg_fc_v1_no_delete_product_batch
before delete on PRODUCT_BATCH
begin
 raise_application_error(-20234,'Hard deletion is disabled in V1.0');
end;
/
create or replace trigger trg_fc_v1_no_delete_defective_stock
before delete on DEFECTIVE_STOCK
begin
 raise_application_error(-20234,'Hard deletion is disabled in V1.0');
end;
/
