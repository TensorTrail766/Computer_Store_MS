-- Execute only in a disposable schema after init.sql and test_rollback.sql.
whenever sqlerror exit failure rollback
set serveroutput on
set define off
set sqlblanklines on
declare
 tag varchar2(32):=rawtohex(sys_guid()); a number; c number; sub number; tmp number; buyer number; prod number; cash number; debt number; doc number; pmt number; bal number; rejected boolean;
begin
 savepoint scope_test;
 insert into staff(full_name,hire_date,role,is_active) values(tag,date '2020-01-01','ADMIN',1) returning staff_id into a;
 insert into categories(category_name,is_active) values(tag,1) returning category_id into c;
 insert into categories(category_name,parent_category_id,is_active) values(tag||'S',c,1) returning category_id into sub;
 rejected:=false;
 begin insert into categories(category_name,parent_category_id,is_active) values(tag||'D',sub,1);
 exception when others then if sqlcode=-20230 then rejected:=true;else raise;end if;end;
 if not rejected then raise_application_error(-20420,'Third category level accepted');end if;
 rejected:=false;
 begin delete from categories where category_id=sub;
 exception when others then if sqlcode=-20234 then rejected:=true;else raise;end if;end;
 if not rejected then raise_application_error(-20421,'Hard delete accepted');end if;
 insert into parties(party_name,party_type,is_active) values(tag,'CUSTOMER',1) returning party_id into buyer;
 insert into products(sku,product_name,category_id,unit_of_measure,selling_price_afn,reorder_level,is_active)
 values(tag,tag,c,'PCS',20,1,1) returning product_id into prod;
 insert into financial_account(account_code,account_name,account_type,cur_code,opening_balance,opening_at,account_purpose,status,created_at)
 values(tag,tag,'CASH','AFN',1000,timestamp '2020-01-01 00:00:00','CASH_DRAWER',1,sys_extract_utc(systimestamp)) returning account_id into cash;
 insert into financial_account(account_code,account_name,account_type,party_id,cur_code,opening_balance,opening_at,account_purpose,status,created_at)
 values(tag||'D',tag,'LOAN_ON_PEOPLE',buyer,'AFN',0,timestamp '2020-01-01 00:00:00','GENERAL_DEBT',1,sys_extract_utc(systimestamp)) returning account_id into debt;
 fcsms_posting.opening_stock(a,prod,5,10,tag||'OPEN');
 insert into sales(invoice_no,customer_id,created_by_staff_id,sale_date,cur_code,exchange_rate,discount,document_status,idempotency_key)
 values(tag,buyer,a,date '2025-01-02','AFN',1,0,'DRAFT',tag) returning sale_id into doc;
 insert into sale_items(sale_id,product_id,qty,unit_price,discount) values(doc,prod,2,20,0);
 fcsms_posting.post_sale(a,doc,cash,10);
 fcsms_posting.post_payment(a,cash,debt,'ACCOUNT_SETTLEMENT',15,1,tag||'PAY','Manual invoice payment',p_sale=>doc);
 select balance into bal from v_account_balances where account_id=debt;
 if bal<>15 then raise_application_error(-20422,'Unexpected receivable');end if;
 rejected:=false;
 begin fcsms_posting.post_payment(a,cash,debt,'ACCOUNT_SETTLEMENT',16,1,tag||'OVER','Overpayment',p_sale=>doc);
 exception when others then if sqlcode=-20100 then rejected:=true;else raise;end if;end;
 if not rejected then raise_application_error(-20423,'Overpayment accepted');end if;
 rejected:=false;
 begin fcsms_posting.reverse_document(a,'SALES',doc,'Dependent payment');
 exception when others then if sqlcode=-20100 then rejected:=true;else raise;end if;end;
 if not rejected then raise_application_error(-20424,'Document reversed with active payment');end if;
 select payment_id into pmt from payments where idempotency_key=tag||'PAY';
 fcsms_posting.reverse_event(a,pmt,tag||'REV','Test payment reversal');
 select balance into bal from v_account_balances where account_id=debt;
 if bal<>30 then raise_application_error(-20425,'Settlement reversal mismatch');end if;
 rollback to scope_test;
 dbms_output.put_line('PASS V1.0 scope and manual invoice settlement; rolled back.');
exception when others then rollback to scope_test;raise;
end;
/
