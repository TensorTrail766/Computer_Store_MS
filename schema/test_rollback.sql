-- Run only in a disposable Oracle development schema, in a clean worksheet.
whenever sqlerror exit failure rollback
set define off
set serveroutput on
set sqlblanklines on
declare
 tag varchar2(32):=rawtohex(sys_guid());
 emp number;supplier number;cat number;prod number;cash_id number;buy_id number;sell_id number;sal number;ex number;
 q number;b number; usd_cash number; afn_cash number; transfer_id number; rejected boolean; root_id number; lot_id number;
 procedure expect_state(expected_q number,expected_cash number) is
 begin
 select qty_in_stock into q from v_product_inventory where product_id=prod;
 select balance into b from v_account_balances where account_id=cash_id;
 if q<>expected_q or b<>expected_cash then raise_application_error(-20400,'Actual stock '||q||' cash '||b);end if;
 end;
begin
 savepoint fc_test;
 insert into staff(full_name,salary,hire_date,role,is_active) values(tag,100,date '2020-01-01','ADMIN',1) returning staff_id into emp;
 insert into parties(party_name,party_type,is_active) values(tag,'SUPPLIER',1) returning party_id into supplier;
 insert into categories(category_name,is_active) values(tag,1) returning category_id into cat;
 insert into products(sku,product_name,category_id,unit_of_measure,selling_price_afn,reorder_level,is_active)
 values(tag,tag,cat,'PCS',20,1,1) returning product_id into prod;
 insert into financial_account(account_code,account_name,account_type,cur_code,opening_balance,opening_at,account_purpose,status,created_at)
 values(tag,tag,'CASH','AFN',1000,timestamp '2020-01-01 00:00:00','CASH_DRAWER',1,sys_extract_utc(systimestamp)) returning account_id into cash_id;
 insert into financial_account(account_code,account_name,account_type,cur_code,opening_balance,opening_at,account_purpose,status,created_at)
 values(tag||'USD',tag,'CASH','USD',0,timestamp '2020-01-01 00:00:00','CASH_DRAWER',1,sys_extract_utc(systimestamp)) returning account_id into usd_cash;
 rejected:=false;
 begin
  fcsms_posting.post_payment(emp,cash_id,usd_cash,'TRANSFER',700,1,tag||'FX','Disallowed cross currency',null,10,70);
 exception when others then if sqlcode=-20100 then rejected:=true; else raise; end if; end;
 if not rejected then raise_application_error(-20401,'Cross-currency transfer accepted');end if;
 expect_state(0,1000);
 insert into financial_account(account_code,account_name,account_type,cur_code,opening_balance,opening_at,account_purpose,status,created_at)
 values(tag||'AFN',tag,'CASH','AFN',0,timestamp '2020-01-01 00:00:00','BANK',1,sys_extract_utc(systimestamp)) returning account_id into afn_cash;
 fcsms_posting.post_payment(emp,cash_id,afn_cash,'TRANSFER',100,1,tag||'TR','Same currency transfer');
 expect_state(0,900);
 select balance into b from v_account_balances where account_id=afn_cash;
 if b<>100 then raise_application_error(-20402,'Expected AFN transfer');end if;
 select payment_id into transfer_id from payments where event_group=tag||'TR' and direction='OUT';
 fcsms_posting.reverse_event(emp,transfer_id,tag||'TRR','Test reversal');
 expect_state(0,1000);
 insert into purchases(party_id,created_by_staff_id,purchase_date,cur_code,exchange_rate,document_status,idempotency_key)
 values(supplier,emp,date '2025-01-01','AFN',1,'DRAFT',tag) returning purchase_id into buy_id;
 insert into purchase_items(purchase_id,product_id,qty,unit_cost,unit_of_measure) values(buy_id,prod,5,10,'PCS');
 fcsms_posting.post_purchase(emp,buy_id,cash_id,50);
 expect_state(5,950);
 insert into sales(invoice_no,created_by_staff_id,sale_date,cur_code,exchange_rate,discount,document_status,idempotency_key)
 values(tag,emp,date '2025-01-02','AFN',1,0,'DRAFT',tag) returning sale_id into sell_id;
 insert into sale_items(sale_id,product_id,qty,unit_price,discount) values(sell_id,prod,2,20,0);
 fcsms_posting.post_sale(emp,sell_id,cash_id,40);
 expect_state(3,990);
 fcsms_posting.reverse_document(emp,'SALES',sell_id,'Test reversal');
 expect_state(5,950);
 fcsms_posting.create_salary(p_actor=>emp, p_staff=>emp, p_month=>date '2025-01-01', p_due=>date '2025-01-31', p_key=>tag);
 select salary_id into sal from staff_salaries where idempotency_key=tag;
 fcsms_posting.post_salary(emp,sal);
 fcsms_posting.pay_salary(emp,sal,cash_id,60,tag);
 expect_state(5,890);
 select expense_id into ex from expenses where salary_id=sal;
 fcsms_posting.reverse_salary_payment(emp,ex,tag||'-R','Test correction');
 fcsms_posting.reverse_salary(emp,sal,'Test reversal');
 expect_state(5,950);
 fcsms_posting.reverse_document(emp,'PURCHASES',buy_id,'Test purchase reversal');
 expect_state(0,1000);
 fcsms_posting.opening_stock(emp,prod,2,10,tag||'opening');
 select movement_id into root_id from inventory_movements where adjustment_reference=tag||'opening';
 fcsms_posting.quarantine_receipt(emp,root_id,2,'PHYSICAL_DAMAGE',tag||'q');
 expect_state(0,1000);
 select defective_stock_id into lot_id from inventory_movements where event_group=tag||'q' and movement_type='IN';
 fcsms_posting.dispose_quarantine(emp,lot_id,1,'RESTORE',tag||'restore','Inspected');
 fcsms_posting.dispose_quarantine(emp,lot_id,1,'WRITE_OFF',tag||'writeoff','Damaged');
 expect_state(1,1000);
 rollback to fc_test;
 dbms_output.put_line('PASS purchase, sale, sale reversal, salary payment and reversal. Test rows rolled back.');
exception when others then rollback to fc_test;raise;
end;
/
