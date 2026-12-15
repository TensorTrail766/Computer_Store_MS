-- FCSMS V1.0 candidate | Oracle 19c | clean development schema only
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
 procedure post_payment(p_actor number,p_cash number,p_other number,p_action varchar2,p_amount number,p_rate number,p_key varchar2,p_note varchar2,p_sale number default null,p_other_amount number default null,p_other_rate number default null,p_purchase number default null);
 procedure reconcile_cash(p_actor number,p_cash number,p_count number,p_rate number,p_key varchar2,p_reason varchar2);
 procedure post_expense(p_actor number,p_cash number,p_category varchar2,p_title varchar2,p_amount number,p_rate number,p_key varchar2);
 procedure create_salary(p_actor number,p_staff number,p_month date,p_due date,p_key varchar2);
 procedure post_salary(p_actor number,p_id number);

 procedure pay_salary(p_actor number,p_id number,p_cash number,p_amount number,p_key varchar2);
 procedure reverse_expense(p_actor number,p_id number,p_key varchar2,p_reason varchar2);
 procedure reverse_salary_payment(p_actor number,p_id number,p_key varchar2,p_reason varchar2);

 procedure reverse_salary(p_actor number,p_id number,p_reason varchar2);
 procedure post_return(p_actor number,p_id number,p_account number default null,p_mode varchar2 default 'CASH');
 procedure post_exchange(p_actor number,p_intake number,p_outgoing number,p_account number default null,p_mode varchar2 default 'CASH');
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
 s number default null,b number default null,r number default null,cp number default null,src number default null,grp varchar2 default null,cnt number default null,other_amount number default null,other_rate number default null) is
 a financial_account%rowtype;bal number;idn number;
 begin
 select * into a from financial_account where account_id=k for update;
 bal:=acct(k,a.account_type,a.cur_code);
 require_ok(amt>0 and amt=round(amt,2) and (a.cur_code<>'AFN' or rate=1) and (dir='IN' or bal>=amt),'Invalid amount, FX or insufficient balance');
 insert into payments(receipt_no,account_id,event_kind,direction,amount,exchange_rate,created_by_staff_id,payment_date,description,idempotency_key,sale_id,purchase_id,return_item_id,counterparty_account_id,counterparty_amount,counterparty_exchange_rate,source_payment_id,event_group,counted_cash_amount)
 values(rawtohex(sys_guid()),k,kind,dir,amt,rate,g_actor,sys_extract_utc(systimestamp),txt,req,s,b,r,cp,case when cp is not null then nvl(other_amount,amt) end,case when cp is not null then nvl(other_rate,rate) end,src,grp,cnt) returning payment_id into idn;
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

 procedure post_payment(p_actor number,p_cash number,p_other number,p_action varchar2,p_amount number,p_rate number,p_key varchar2,p_note varchar2,p_sale number default null,p_other_amount number default null,p_other_rate number default null,p_purchase number default null) is
 a financial_account%rowtype;c financial_account%rowtype;bal number;dir varchar2(3);k number; native_amount number; native_rate number;
 actor_role varchar2(40); bill_party number; bill_cc char(3); bill_total number; bill_paid number; bill_discount number;
begin
 savepoint sp_post_payment;
 authorize_user(p_actor,0);
 select role into actor_role from staff where staff_id=p_actor;
 require_ok(actor_role<>'SALES' or p_action in ('ACCOUNT_SETTLEMENT','ADVANCE'),'Role denied');
 -- Lock selected bill before the accounts to follow the document posting lock order.
 if p_action='ACCOUNT_SETTLEMENT' and p_sale is not null then
  select customer_id,cur_code,discount into bill_party,bill_cc,bill_discount from sales where sale_id=p_sale and document_status='POSTED' for update;
  require_ok(bill_party is not null,'Registered customer required');
  select nvl(sum(round(qty*unit_price-discount,2)),0)-bill_discount into bill_total from sale_items where sale_id=p_sale;
 elsif p_action='ADVANCE' and p_sale is not null then
  select customer_id,cur_code into bill_party,bill_cc from sales where sale_id=p_sale and document_status='DRAFT' for update;
 elsif p_action='ACCOUNT_SETTLEMENT' and p_purchase is not null then
  select party_id,cur_code into bill_party,bill_cc from purchases where purchase_id=p_purchase and document_status='POSTED' for update;
  select nvl(sum(round(qty*unit_cost,2)),0) into bill_total from purchase_items where purchase_id=p_purchase;
 end if;
 for v in (select account_id from financial_account where account_id in (p_cash,p_other) order by account_id for update) loop null;end loop;
 select * into a from financial_account where account_id=p_other and status=1;
 select * into c from financial_account where account_id=p_cash and account_type='CASH';
 bal:=acct(p_other,a.account_type,a.cur_code);
 native_amount:=nvl(p_other_amount,p_amount);
 native_rate:=nvl(p_other_rate,p_rate);
 require_ok(c.cur_code=a.cur_code and native_amount=p_amount and native_rate=p_rate,'V1.0 permits same-currency transactions only');
 require_ok(native_rate>0 and native_rate=round(native_rate,8) and p_rate=round(p_rate,8)
 and native_amount>0 and native_amount=round(native_amount,2)
 and (a.cur_code<>'AFN' or native_rate=1)
 and round(p_amount*p_rate,2)=round(native_amount*native_rate,2),'Inconsistent executed conversion');
 require_ok((p_action in ('ADVANCE','ACCOUNT_SETTLEMENT') or p_sale is null) and (p_action='ACCOUNT_SETTLEMENT' or p_purchase is null) and (p_sale is null or p_purchase is null),'Invalid source selection');
 if actor_role='SALES' then
  require_ok((p_action='ADVANCE' and a.account_purpose='DEPOSIT') or (p_action='ACCOUNT_SETTLEMENT' and a.account_type='LOAN_ON_PEOPLE' and a.account_purpose='GENERAL_DEBT'),'Sales may collect customer payments only');
 end if;
 if p_action='ACCOUNT_SETTLEMENT' and (p_sale is not null or p_purchase is not null) then
  require_ok(bill_party=a.party_id and bill_cc=a.cur_code and ((p_sale is not null and a.account_type='LOAN_ON_PEOPLE') or (p_purchase is not null and a.account_type='PEOPLE_LOAN_ON_SHOP')),'Bill/account mismatch');
  select nvl(sum(case when p.event_kind='REVERSAL' then -p.amount else p.amount end),0) into bill_paid
  from payments p left join payments original on original.payment_id=p.source_payment_id
  where ((p_sale is not null and p.sale_id=p_sale) or (p_purchase is not null and p.purchase_id=p_purchase))
  and (p.event_kind in ('IMMEDIATE','ACCOUNT_SETTLEMENT') or (p.event_kind='REVERSAL' and original.event_kind in ('IMMEDIATE','ACCOUNT_SETTLEMENT')));
  require_ok(native_amount<=bill_total-bill_paid,'Payment exceeds selected bill residual');
 end if;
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
 if p_action<>'TRANSFER' then pay(p_cash,p_action,dir,p_amount,p_rate,p_key,p_note,s=>p_sale,b=>p_purchase,cp=>p_other,other_amount=>native_amount,other_rate=>native_rate);end if;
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

 procedure create_salary(p_actor number,p_staff number,p_month date,p_due date,p_key varchar2) is
 b number;
begin
 savepoint sp_create_salary;
 authorize_user(p_actor,2);
 select salary into b from staff where staff_id=p_staff and is_active=1 and salary is not null and hire_date<add_months(p_month,1) for update;
 insert into staff_salaries(staff_id,salary_month,base_salary,due_date,document_status,created_by_staff_id,idempotency_key) values(p_staff,p_month,b,p_due,'DRAFT',p_actor,p_key);
 g_actor:=null;
exception when others then
 g_actor:=null; rollback to sp_create_salary; raise;
end create_salary;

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


 procedure pay_salary(p_actor number,p_id number,p_cash number,p_amount number,p_key varchar2) is
 k number; bal number;
begin
 savepoint sp_pay_salary;
 authorize_user(p_actor,1);
 select salary_id into k from staff_salaries where salary_id=p_id and document_status='POSTED' for update;
 select remaining_amount into bal from v_staff_salary_summary where salary_id=p_id;
 require_ok(p_amount>0 and p_amount=round(p_amount,2) and p_amount<=bal,'Salary payment exceeds outstanding amount');
 expense(p_cash,'SALARY','Salary '||p_id,p_amount,1,p_key,p_id);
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

 procedure post_return_internal(p_actor number,p_id number,p_account number default null,p_mode varchar2 default 'CASH') is
 h returns%rowtype;par returns%rowtype; origin returns%rowtype; prior_issue boolean:=false;prod number;party number;allowed number;used number;left_qty number;q number;price number;amt number;bal number;cnt number:=0;sku_code varchar2(80);a financial_account%rowtype;dir varchar2(3);kind varchar2(40);k number;issued number;w_end date;u varchar2(40);
begin
 savepoint sp_post_return;
 authorize_user(p_actor,1);
 select * into h from returns where return_id=p_id and document_status='DRAFT' for update;
 require_ok(h.return_date<=cast(systimestamp at time zone 'Asia/Kabul' as date),'Future return');
 if h.parent_return_id is not null then
 select * into par from returns where return_id=h.parent_return_id and document_status='POSTED' and return_type=h.return_type and cur_code=h.cur_code and return_date<=h.return_date for update;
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
 select customer_id into party from sales where sale_id=origin.sale_id and document_status='POSTED' and cur_code=h.cur_code and sale_date<=h.return_date for update;
 elsif origin.purchase_id is not null then
 select party_id into party from purchases where purchase_id=origin.purchase_id and document_status='POSTED' and cur_code=h.cur_code and purchase_date<=h.return_date for update;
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
end post_return_internal;

 procedure post_return(p_actor number,p_id number,p_account number default null,p_mode varchar2 default 'CASH') is
 kind varchar2(40); r_type varchar2(40); r_dir varchar2(40);
begin
 savepoint sp_direct_return;
 authorize_user(p_actor,1);
 select resolution_type,return_type,return_direction into kind,r_type,r_dir from returns where return_id=p_id and document_status='DRAFT' for update;
 require_ok(kind<>'INTAKE' or (r_type='SUPPLIER' and r_dir='TO'),'Customer exchange or replacement must use post_exchange');
 require_ok(kind not in ('EXCHANGE','REPLACEMENT') or (r_type='SUPPLIER' and r_dir='FROM' and kind='REPLACEMENT'),'Customer exchange or replacement must use post_exchange');
 require_ok(p_mode in ('CASH','OFFSET','DEFER','DEBT'),'Choose explicit settlement mode');
 post_return_internal(p_actor,p_id,p_account,p_mode);
 g_actor:=null;
exception when others then
 g_actor:=null; rollback to sp_direct_return; raise;
end post_return;

 procedure post_exchange(p_actor number,p_intake number,p_outgoing number,p_account number default null,p_mode varchar2 default 'CASH') is
 k number;
begin
 savepoint sp_exchange;
 authorize_user(p_actor,1);
 select return_id into k from returns where return_id=p_intake and resolution_type='INTAKE' and document_status='DRAFT' for update;
 select return_id into k from returns where return_id=p_outgoing and parent_return_id=p_intake and resolution_type in ('EXCHANGE','REPLACEMENT') and document_status='DRAFT' for update;
 require_ok(p_mode in ('CASH','OFFSET','DEFER','DEBT'),'Choose explicit settlement mode');
 -- The two internal physical legs are committed together by the service.
 post_return_internal(p_actor,p_intake,null,'CASH');
 post_return_internal(p_actor,p_outgoing,p_account,p_mode);
 -- Do not leave a newly created intake partially unresolved.
 select count(*) into k from return_items i where i.return_id=p_intake and i.qty<>(select nvl(sum(j.qty),0) from return_items j where j.return_id=p_outgoing and j.parent_return_item_id=i.return_item_id);
 require_ok(k=0,'Every returned quantity must have a matching outgoing quantity');
 g_actor:=null;
exception when others then
 g_actor:=null; rollback to sp_exchange; raise;
end post_exchange;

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
 pay(p.account_id,'REVERSAL',case p.direction when 'IN' then 'OUT' else 'IN' end,p.amount,p.exchange_rate,p_key||'-'||p.payment_id,p_reason,s=>p.sale_id,b=>p.purchase_id,cp=>p.counterparty_account_id,src=>p.payment_id,grp=>p_key,other_amount=>p.counterparty_amount,other_rate=>p.counterparty_exchange_rate);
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
 select count(*) into k from payments p where p.event_kind='ACCOUNT_SETTLEMENT'
 and ((p_type='SALES' and p.sale_id=p_id) or (p_type='PURCHASES' and p.purchase_id=p_id))
 and not exists(select 1 from payments z where z.event_kind='REVERSAL' and z.source_payment_id=p.payment_id);
 require_ok(k=0,'Reverse linked bill settlements first');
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
