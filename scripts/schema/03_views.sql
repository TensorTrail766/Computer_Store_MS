whenever sqlerror exit failure rollback
set define off
set serveroutput on
set sqlblanklines on
prompt 03_views
create or replace view v_product_inventory as
select p.product_id,p.sku,p.product_name,p.reorder_level,p.is_active,nvl(b.q,0) qty_in_stock,nvl(b.v,0) stock_value_afn,
case when nvl(b.q,0)=0 then 'OUT_OF_STOCK' when b.q<=p.reorder_level then 'LOW_STOCK' else 'IN_STOCK' end stock_status
from products p left join (select product_id,sum(remaining_qty) q,round(sum(remaining_qty*unit_cost_afn),2) v from product_batch group by product_id) b on b.product_id=p.product_id
where p.sku not like 'SKU-SRV-%' and p.sku not like 'SKU-REP-%'
with read only;

create or replace view v_account_balances as
with paid as (
select p.sale_id,p.purchase_id,sum(p.amount*case when p.event_kind='REVERSAL' then -1 else 1 end) native_paid
from payments p left join payments s on s.payment_id=p.source_payment_id
where p.event_kind='IMMEDIATE' or (p.event_kind='REVERSAL' and s.event_kind='IMMEDIATE')
group by p.sale_id,p.purchase_id),
credit as (
select s.customer_id party_id,s.cur_code,'LOAN_ON_PEOPLE' typ,l.total-s.discount-nvl(p.native_paid,0) amt
from sales s join (select sale_id,sum(round(qty*unit_price-discount,2)) total from sale_items group by sale_id) l on l.sale_id=s.sale_id
left join paid p on p.sale_id=s.sale_id where s.document_status='POSTED'
union all
select s.party_id,s.cur_code,'PEOPLE_LOAN_ON_SHOP',l.total-nvl(p.native_paid,0)
from purchases s join (select purchase_id,sum(round(qty*unit_cost,2)) total from purchase_items group by purchase_id) l on l.purchase_id=s.purchase_id
left join paid p on p.purchase_id=s.purchase_id where s.document_status='POSTED'),
legs as (
select account_id,case direction when 'IN' then amount else -amount end amt from payments
union all
select p.counterparty_account_id,nvl(p.counterparty_amount,p.amount)*
case when nvl(s.event_kind,p.event_kind) in ('CASH_LOAN','ADVANCE') then 1 else -1 end*
case when p.event_kind='REVERSAL' then -1 else 1 end
from payments p left join payments s on p.event_kind='REVERSAL' and s.payment_id=p.source_payment_id where p.counterparty_account_id is not null
union all select account_id,case when reversal_of_expense_id is null then -amount else amount end from expenses
union all select a.account_id,c.amt from credit c join financial_account a on a.party_id=c.party_id and a.cur_code=c.cur_code and a.account_type=c.typ and a.account_purpose='GENERAL_DEBT')
select a.account_id,a.account_code,a.account_name,a.party_id,a.account_type,a.account_purpose,a.cur_code,a.status,
case when a.account_purpose in ('REFUND','DEPOSIT','STORE_CREDIT') then 1 else 0 end is_temporary,
a.opening_balance+nvl(l.delta,0) balance
from financial_account a left join (select account_id,sum(amt) delta from legs group by account_id) l on l.account_id=a.account_id
with read only;

create or replace view v_expense_snapshot as
with e as (select trunc(cast(from_tz(expense_date,'UTC') at time zone 'Asia/Kabul' as date)) business_date,expense_category,
fn_convert_to_afn(amount,exchange_rate)*case when reversal_of_expense_id is null then 1 else -1 end amt,salary_id from expenses)
select business_date,expense_category,sum(amt) expense_afn,sum(case when salary_id is null then amt else 0 end) pnl_expense_afn from e group by business_date,expense_category
with read only;

create or replace view v_daily_operations_summary as
with x as (
select trunc(s.sale_date) d,fn_convert_to_afn(l.t-s.discount,s.exchange_rate) sales_afn,0 cin,0 cout,0 exp,
fn_convert_to_afn(l.t-s.discount-nvl(p.paid,0),s.exchange_rate) credit
from sales s join (select sale_id,sum(round(qty*unit_price-discount,2)) t from sale_items group by sale_id) l on l.sale_id=s.sale_id
left join (select sale_id,sum(amount) paid from payments where event_kind='IMMEDIATE' group by sale_id) p on p.sale_id=s.sale_id where s.document_status='POSTED'
union all select trunc(cast(from_tz(p.payment_date,'UTC') at time zone 'Asia/Kabul' as date)),0,
case when p.direction='IN' then fn_convert_to_afn(p.amount,p.exchange_rate) else 0 end,
case when p.direction='OUT' then fn_convert_to_afn(p.amount,p.exchange_rate) else 0 end,0,0
from payments p join financial_account a on a.account_id=p.account_id left join payments s on s.payment_id=p.source_payment_id
where a.account_type='CASH' and p.event_kind not in ('TRANSFER','CASH_ADJUSTMENT') and (p.event_kind<>'REVERSAL' or s.event_kind not in ('TRANSFER','CASH_ADJUSTMENT'))
union all select business_date,0,greatest(-expense_afn,0),greatest(expense_afn,0),expense_afn,0 from v_expense_snapshot)
select d business_date,sum(sales_afn) sales_afn,sum(cin) cash_in_afn,sum(cout) cash_out_afn,sum(exp) expenses_afn,sum(credit) new_credit_afn,sum(cin-cout) net_cash_flow_afn,
sum(sum(cin-cout)) over(order by d) cumulative_flow_afn from x group by d
with read only;

create or replace view v_repair_tickets_summary as
select s.sale_id,s.invoice_no,s.customer_id,c.party_name,s.document_status,s.sale_date,s.invoice_note,nvl(p.amt,0) advance_afn
from sales s left join parties c on c.party_id=s.customer_id left join
(select p.sale_id,sum(case when p.event_kind='ADVANCE' then 1 else -1 end*fn_convert_to_afn(p.amount,p.exchange_rate)) amt
from payments p left join payments a on a.payment_id=p.source_payment_id
where p.event_kind='ADVANCE' or (a.event_kind='ADVANCE' and p.event_kind in ('REFUND','REVERSAL','IMMEDIATE')) group by p.sale_id) p on p.sale_id=s.sale_id
where exists(select 1 from sale_items i join products p on p.product_id=i.product_id where i.sale_id=s.sale_id and p.sku like 'SKU-REP-%')
with read only;

create or replace view v_service_revenue_summary as
with l as (select i.*,round(qty*unit_price-discount,2) net,sum(round(qty*unit_price-discount,2)) over(partition by sale_id) subtotal from sale_items i),
x as (select trunc(s.sale_date) d,l.product_id,fn_convert_to_afn(l.net-nvl(s.discount*l.net/nullif(l.subtotal,0),0),s.exchange_rate) amt
from l join sales s on s.sale_id=l.sale_id where s.document_status='POSTED'
union all select trunc(r.return_date),i.product_id,-fn_convert_to_afn(j.qty*j.unit_value,r.exchange_rate) from returns r join return_items j on j.return_id=r.return_id join sale_items i on i.sale_item_id=j.sale_item_id
where r.document_status='POSTED' and r.return_type='CUSTOMER' and r.return_direction='FROM' and j.parent_return_item_id is null)
select x.d business_date,trunc(x.d,'MM') month_start,p.product_id,p.sku,sum(x.amt) revenue_afn,0 cogs_afn from x join products p on p.product_id=x.product_id
where p.sku like 'SKU-REP-%' or p.sku like 'SKU-SRV-%' group by x.d,p.product_id,p.sku
with read only;

create or replace view v_resolution as
with active_lines as (select i.*,r.return_direction,r.return_type,r.resolution_type from return_items i join returns r on r.return_id=i.return_id where r.document_status='POSTED'),
children as (select parent_return_item_id,sum(qty) q from active_lines group by parent_return_item_id),
money as (select return_item_id,sum(case direction when 'IN' then 1 else -1 end*fn_convert_to_afn(amount,exchange_rate)) amt from payments group by return_item_id),
mv as (select return_item_id,sum(case movement_type when 'IN' then qty else -qty end) q from inventory_movements group by return_item_id),
lot as (select defective_stock_id,sum(case movement_type when 'IN' then qty else 0 end) q,sum(case movement_type when 'OUT' then qty else 0 end) used from inventory_movements group by defective_stock_id),
x as (select i.return_item_id,cast(null as number) defective_stock_id,i.parent_return_item_id,i.qty,
case when i.resolution_type='INTAKE' then nvl(c.q,0) else i.qty end resolved_qty,nvl(c.q,0) linked_qty,nvl(m.q,0) stock_change,nvl(p.amt,0) signed_amount_afn
from active_lines i left join children c on c.parent_return_item_id=i.return_item_id left join mv m on m.return_item_id=i.return_item_id left join money p on p.return_item_id=i.return_item_id
union all select null,d.defective_stock_id,d.return_item_id,nvl(l.q,0),nvl(l.used,0),0,nvl(l.q-l.used,0),0 from defective_stock d left join lot l on l.defective_stock_id=d.defective_stock_id)
select x.*,case when resolved_qty>=qty and qty>0 then 'COMPLETED' when resolved_qty>0 then 'PARTIALLY_RESOLVED' else 'PENDING' end resolution_status from x
with read only;

create or replace view v_staff_salary_summary as
with e as (select salary_id,sum(case when reversal_of_expense_id is null then amount else -amount end) cash_amt from expenses group by salary_id),
p as (select salary_id,sum(case when event_kind='SALARY_OFFSET' then amount else -amount end) offset_amt from payments where salary_id is not null group by salary_id),
a as (select record_id,max(case when new_status='DRAFT' then action_date end) created_at,max(case when new_status='POSTED' then action_date end) posted_at,max(case when new_status='POSTED' then staff_id end) approved_by,
max(case when new_status='REVERSED' then action_date end) reversed_at,max(case when new_status='CANCELED' then action_date end) canceled_at from audit_log where table_name='STAFF_SALARIES' group by record_id),
x as (select s.*,f.full_name,a.created_at,a.posted_at,a.approved_by,a.reversed_at,a.canceled_at,s.base_salary+s.bonus-s.deduction net_salary,nvl(e.cash_amt,0) cash_paid_amount,nvl(p.offset_amt,0) offset_amount
from staff_salaries s join staff f on f.staff_id=s.staff_id left join e on e.salary_id=s.salary_id left join p on p.salary_id=s.salary_id left join a on a.record_id=s.salary_id),
y as (select x.*,cash_paid_amount+offset_amount paid_amount,case when document_status='POSTED' then net_salary-cash_paid_amount-offset_amount else 0 end remaining_amount from x)
select y.*,case when document_status<>'POSTED' then 'NOT_APPLICABLE' when remaining_amount=0 then 'PAID' when paid_amount=0 then 'UNPAID' else 'PARTIAL' end payment_status,
case when remaining_amount>0 and due_date<trunc(cast(systimestamp at time zone 'Asia/Kabul' as date)) then 1 else 0 end overdue from y
with read only;

