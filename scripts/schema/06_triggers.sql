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


--audit log for 18 master tables CRUD operations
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
SET SERVEROUTPUT ON
SET DEFINE OFF

WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

DECLARE

    v_tables SYS.ODCIVARCHAR2LIST :=
        SYS.ODCIVARCHAR2LIST(
            'STAFF',
            'PARTIES',
            'BRANDS',
            'CATEGORIES',
            'PRODUCTS',
            'FINANCIAL_ACCOUNT',
            'PURCHASES',
            'PURCHASE_ITEMS',
            'SALES',
            'SALE_ITEMS',
            'RETURNS',
            'RETURN_ITEMS',
            'PRODUCT_BATCH',
            'DEFECTIVE_STOCK',
            'INVENTORY_MOVEMENTS',
            'PAYMENTS',
            'EXPENSES',
            'STAFF_SALARIES'
        );

    v_table        VARCHAR2(128);
    v_trigger      VARCHAR2(128);
    v_pk           VARCHAR2(128);
    v_events       VARCHAR2(100);
    v_old_fields   VARCHAR2(32767);
    v_new_fields   VARCHAR2(32767);
    v_old_status   VARCHAR2(500);
    v_new_status   VARCHAR2(500);
    v_sql          CLOB;
    v_errors       NUMBER;
    v_lifecycle    BOOLEAN;
    v_append_only  BOOLEAN;

BEGIN

    FOR i IN 1 .. v_tables.COUNT LOOP

        v_table := v_tables(i);

        v_trigger := 'TRG_FC_' || v_table || '_AUDIT';

        v_old_fields := NULL;
        v_new_fields := NULL;

        v_old_status := 'NULL';
        v_new_status := 'NULL';

        -- Identify primary key
        SELECT cc.column_name
        INTO v_pk
        FROM user_constraints c
        JOIN user_cons_columns cc
          ON cc.constraint_name = c.constraint_name
        WHERE c.table_name = v_table
          AND c.constraint_type = 'P'
          AND cc.position = 1;

        -- Existing lifecycle auditing
        v_lifecycle := v_table IN (
            'PURCHASES',
            'SALES',
            'RETURNS',
            'STAFF_SALARIES'
        );

        -- Existing append-only tables
        v_append_only := v_table IN (
            'INVENTORY_MOVEMENTS',
            'PAYMENTS',
            'EXPENSES'
        );

        IF v_lifecycle THEN

            -- Creation and status changes are already audited
            v_events := 'UPDATE';

        ELSIF v_append_only THEN

            v_events := 'INSERT';

        ELSE

            v_events := 'INSERT OR UPDATE OR DELETE';

        END IF;

        -- Construct JSON field definitions
        FOR c IN (
            SELECT column_name, data_type
            FROM user_tab_columns
            WHERE table_name = v_table
            ORDER BY column_id
        ) LOOP

            -- Never expose passwords
            IF c.column_name = 'PASSWORD_HASH' THEN

                CONTINUE;

            END IF;

            -- Avoid duplicating lifecycle status audit
            IF v_lifecycle
               AND c.column_name = 'DOCUMENT_STATUS'
            THEN

                CONTINUE;

            END IF;

            IF v_old_fields IS NOT NULL THEN

                v_old_fields := v_old_fields || ',';
                v_new_fields := v_new_fields || ',';

            END IF;

            v_old_fields :=
                v_old_fields ||
                '''' || LOWER(c.column_name) ||
                ''' VALUE :OLD.' || c.column_name;

            v_new_fields :=
                v_new_fields ||
                '''' || LOWER(c.column_name) ||
                ''' VALUE :NEW.' || c.column_name;

            -- Capture master-table activation status
            IF c.column_name IN ('IS_ACTIVE', 'STATUS') THEN

                v_old_status :=
                    'TO_CHAR(:OLD.' || c.column_name || ')';

                v_new_status :=
                    'TO_CHAR(:NEW.' || c.column_name || ')';

            END IF;

        END LOOP;

        -- Build trigger
        v_sql :=
            'CREATE OR REPLACE TRIGGER ' || v_trigger ||
            ' AFTER ' || v_events ||
            ' ON ' || v_table ||
            ' FOR EACH ROW
            DECLARE
                v_action VARCHAR2(80);
                v_id NUMBER;
                v_old CLOB;
                v_new CLOB;
            BEGIN

                IF INSERTING THEN
                    v_action := ''INSERT'';
                    v_id := :NEW.' || v_pk || ';

                ELSIF UPDATING THEN
                    v_action := ''UPDATE'';
                    v_id := :NEW.' || v_pk || ';

                ELSE
                    v_action := ''DELETE'';
                    v_id := :OLD.' || v_pk || ';
                END IF;

                IF UPDATING OR DELETING THEN

                    SELECT JSON_OBJECT(
                        ' || v_old_fields || '
                        NULL ON NULL RETURNING CLOB
                    )
                    INTO v_old
                    FROM dual;

                END IF;

                IF INSERTING OR UPDATING THEN

                    SELECT JSON_OBJECT(
                        ' || v_new_fields || '
                        NULL ON NULL RETURNING CLOB
                    )
                    INTO v_new
                    FROM dual;

                END IF;

                -- Ignore updates that change no tracked values
                IF UPDATING THEN

                    IF DBMS_LOB.COMPARE(v_old, v_new) = 0 THEN
                        RETURN;
                    END IF;

                END IF;

                FCSMS_AUDIT.log_change(
                    p_table      => ''' || v_table || ''',
                    p_record_id  => v_id,
                    p_action     => v_action,
                    p_old_data   => v_old,
                    p_new_data   => v_new,
                    p_old_status => ' || v_old_status || ',
                    p_new_status => ' || v_new_status || '
                );

            END;';

        EXECUTE IMMEDIATE v_sql;

        -- Verify compilation
        SELECT COUNT(*)
        INTO v_errors
        FROM user_errors
        WHERE name = v_trigger
          AND type = 'TRIGGER'
          AND attribute = 'ERROR';

        IF v_errors > 0 THEN

            RAISE_APPLICATION_ERROR(
                -20901,
                'Compilation failed: ' || v_trigger
            );

        END IF;

        DBMS_OUTPUT.PUT_LINE(
            'Created successfully: ' || v_trigger
        );

    END LOOP;

END;
/

-- trigger for password hashing
CREATE OR REPLACE TRIGGER TRG_FC_STAFF_PASSWORD_AUDIT

AFTER UPDATE OF password_hash ON STAFF

FOR EACH ROW

BEGIN

    IF (:OLD.password_hash IS NULL
        AND :NEW.password_hash IS NOT NULL)

       OR (:OLD.password_hash IS NOT NULL
           AND :NEW.password_hash IS NULL)

       OR (:OLD.password_hash <> :NEW.password_hash)

    THEN

        FCSMS_AUDIT.log_change(
            p_table     => 'STAFF',
            p_record_id => :NEW.staff_id,
            p_action    => 'PASSWORD_CHANGED',
            p_old_data  => NULL,
            p_new_data  => '{"password_changed":true}'
        );

    END IF;

END;
/