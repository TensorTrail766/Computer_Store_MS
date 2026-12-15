-- Development only. Candidate regression fixture; execute in Oracle after init.
whenever sqlerror exit failure rollback
set define off
set serveroutput on
set sqlblanklines on
declare
 tag varchar2(32):=rawtohex(sys_guid());
 actor number; buyer number; cat number; prod number; cash number; sale_doc number; line_id number;
 ret number; parent_id number; parent_line number; out_id number; q number; b number; rejected boolean;
 procedure check_state(eq number,eb number) is
 begin
  select qty_in_stock into q from v_product_inventory where product_id=prod;
  select balance into b from v_account_balances where account_id=cash;
  if q<>eq or b<>eb then raise_application_error(-20430,'Unexpected stock '||q||' or cash '||b);end if;
 end;
begin
 savepoint v1_return_test;
 insert into staff(full_name,hire_date,role,is_active) values(tag,date '2020-01-01','ADMIN',1) returning staff_id into actor;
 insert into parties(party_name,party_type,is_active) values(tag,'CUSTOMER',1) returning party_id into buyer;
 insert into categories(category_name,is_active) values(tag,1) returning category_id into cat;
 insert into products(sku,product_name,category_id,unit_of_measure,selling_price_afn,reorder_level,is_active)
 values(tag,tag,cat,'PCS',20,1,1) returning product_id into prod;
 insert into financial_account(account_code,account_name,account_type,cur_code,opening_balance,opening_at,account_purpose,status,created_at)
 values(tag,tag,'CASH','AFN',1000,timestamp '2020-01-01 00:00:00','CASH_DRAWER',1,sys_extract_utc(systimestamp)) returning account_id into cash;
 fcsms_posting.opening_stock(actor,prod,5,10,tag||'OPEN');
 insert into sales(invoice_no,customer_id,created_by_staff_id,sale_date,cur_code,exchange_rate,discount,document_status,idempotency_key)
 values(tag,buyer,actor,date '2025-01-01','AFN',1,0,'DRAFT',tag) returning sale_id into sale_doc;
 insert into sale_items(sale_id,product_id,qty,unit_price,discount)
 values(sale_doc,prod,2,20,0) returning sale_item_id into line_id;
 fcsms_posting.post_sale(actor,sale_doc,cash,40);
 check_state(3,1040);
 -- Direct cash refund for one item; restore original receipt.
 insert into returns(return_type,return_direction,sale_id,staff_id,return_date,resolution_type,cur_code,exchange_rate,document_status,idempotency_key)
 values('CUSTOMER','FROM',sale_doc,actor,date '2025-01-02','REFUND','AFN',1,'DRAFT',tag||'REF') returning return_id into ret;
 insert into return_items(return_id,sale_item_id,qty,condition_status,unit_value,reason)
 values(ret,line_id,1,'SELLABLE',20,'NO_LONGER_NEEDED');
 fcsms_posting.post_return(actor,ret,cash,'CASH');
 check_state(4,1020);
 -- Customer exchange must be atomic, not standalone intake.
 insert into returns(return_type,return_direction,sale_id,staff_id,return_date,resolution_type,cur_code,exchange_rate,document_status,idempotency_key)
 values('CUSTOMER','FROM',sale_doc,actor,date '2025-01-03','INTAKE','AFN',1,'DRAFT',tag||'IN') returning return_id into parent_id;
 insert into return_items(return_id,sale_item_id,qty,condition_status,unit_value,reason)
 values(parent_id,line_id,1,'SELLABLE',20,'WRONG_ITEM') returning return_item_id into parent_line;
 rejected:=false;
 begin fcsms_posting.post_return(actor,parent_id,null,'CASH');
 exception when others then if sqlcode=-20100 then rejected:=true;else raise;end if;end;
 if not rejected then raise_application_error(-20431,'Standalone customer intake accepted');end if;
 check_state(4,1020);
 insert into returns(parent_return_id,return_type,return_direction,staff_id,return_date,resolution_type,cur_code,exchange_rate,document_status,idempotency_key)
 values(parent_id,'CUSTOMER','TO',actor,date '2025-01-03','EXCHANGE','AFN',1,'DRAFT',tag||'OUT') returning return_id into out_id;
 insert into return_items(return_id,parent_return_item_id,product_id,qty,condition_status,unit_value)
 values(out_id,parent_line,prod,1,'SELLABLE',20);
 fcsms_posting.post_exchange(actor,parent_id,out_id,null,'CASH');
 check_state(4,1020);
 select count(*) into q from returns where return_id in (parent_id,out_id) and document_status='POSTED';
 if q<>2 then raise_application_error(-20432,'Paired return did not post both legs');end if;
 rollback to v1_return_test;
 dbms_output.put_line('PASS direct refund, paired exchange, standalone intake rejection; rolled back.');
exception when others then rollback to v1_return_test; raise;
end;
/
