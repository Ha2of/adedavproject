CREATE FUNCTION bank.credit_risk(p_client integer) RETURNS text
LANGUAGE plpgsql STABLE AS $$
DECLARE ratio numeric;
BEGIN
    SELECT CASE WHEN count(*)=count(d.principal) THEN sum(d.principal)/f.revenue END
    INTO ratio
    FROM bank.borrower b JOIN bank.financials f USING(client_id)
    LEFT JOIN bank.debt d USING(loan_id)
    WHERE b.client_id=p_client AND f.fiscal_year=1998 GROUP BY f.revenue;
    RETURN CASE WHEN ratio IS NULL THEN 'UNKNOWN' WHEN ratio >= 0.30 THEN 'HIGH'
                WHEN ratio >= 0.15 THEN 'MEDIUM' ELSE 'LOW' END;
END $$;

CREATE FUNCTION bank.check_limit() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,pg_temp AS $$
DECLARE prior_revenue numeric;
BEGIN
    SELECT f.revenue INTO prior_revenue
    FROM bank.account_holder h JOIN bank.financials f USING(client_id)
    WHERE h.account_id=NEW.account_id AND h.holder_type='OWNER'
      AND f.fiscal_year=extract(year FROM NEW.issued_on)::int-1
    FOR SHARE OF f,h;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Нет владельца или отчёта за предыдущий год' USING ERRCODE='23514';
    END IF;
    IF NEW.amount > prior_revenue*0.5 THEN
        RAISE EXCEPTION 'Кредит % превышает 50%% выручки. Лимит %', NEW.amount, prior_revenue*0.5
            USING ERRCODE='23514';
    END IF;
    RETURN NEW;
END $$;
CREATE TRIGGER enforce_limit BEFORE INSERT OR UPDATE ON bank.loan
FOR EACH ROW EXECUTE FUNCTION bank.check_limit();

CREATE FUNCTION bank.audit_write() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,pg_temp AS $$
BEGIN
    INSERT INTO bank.audit_log(login_name,active_role,relation_name,action,old_data,new_data)
    VALUES(session_user,coalesce(nullif(current_setting('role'),'none'),session_user),
           TG_TABLE_NAME,TG_OP,to_jsonb(OLD),to_jsonb(NEW));
    RETURN NULL;
END $$;
DO $$
DECLARE rel text;
BEGIN
    FOREACH rel IN ARRAY ARRAY['client','account','account_holder','card','loan','payment_order',
                               'account_transaction','financials','debt','collateral'] LOOP
        EXECUTE format('CREATE TRIGGER log_row AFTER INSERT OR UPDATE OR DELETE ON bank.%I
                        FOR EACH ROW EXECUTE FUNCTION bank.audit_write()',rel);
    END LOOP;
END $$;
