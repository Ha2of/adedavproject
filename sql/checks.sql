-- Демонстрация не меняет портфель. Все тестовые записи откатываются.
BEGIN;
DO $$
BEGIN
    IF (SELECT count(*) FROM bank.account_transaction)<>1056320
       OR (SELECT count(*) FROM bank.borrower)<>682
       OR (SELECT count(*) FROM bank.portfolio)<>682 THEN
        RAISE EXCEPTION 'Ошибка полноты загрузки';
    END IF;
    IF EXISTS (SELECT FROM bank.borrower b LEFT JOIN bank.financials f
        ON f.client_id=b.client_id AND f.fiscal_year=extract(year FROM b.issued_on)-1
        WHERE f.revenue IS NULL OR b.amount>f.revenue/2) THEN
        RAISE EXCEPTION 'Нарушение исторического лимита';
    END IF;
END $$;
SET LOCAL ROLE berka_analyst;
SELECT * FROM bank.risk_summary ORDER BY risk;
DO $$
BEGIN
    BEGIN
        PERFORM * FROM bank.client;
        RAISE EXCEPTION 'Открыт доступ к клиентам';
    EXCEPTION WHEN insufficient_privilege THEN RAISE NOTICE 'OK: чтение клиентов запрещено';
    END;
    BEGIN
        DELETE FROM bank.loan WHERE false;
        RAISE EXCEPTION 'Открыто удаление договоров';
    EXCEPTION WHEN insufficient_privilege THEN RAISE NOTICE 'OK: удаление запрещено';
    END;
END $$;
RESET ROLE;
SET LOCAL ROLE berka_operator;
DO $$
DECLARE item bank.loan%ROWTYPE;
BEGIN
    SELECT * INTO STRICT item FROM bank.loan ORDER BY loan_id LIMIT 1;
    UPDATE bank.loan SET status=status WHERE loan_id=item.loan_id;
    BEGIN
        UPDATE bank.loan SET amount=999999999 WHERE loan_id=item.loan_id;
        RAISE EXCEPTION 'Лимит не сработал';
    EXCEPTION WHEN check_violation THEN RAISE NOTICE 'OK: %', SQLERRM;
    END;
    BEGIN
        INSERT INTO bank.loan VALUES(-1,item.account_id,'2099-01-01',1000,10,100,'C');
        RAISE EXCEPTION 'Допущен кредит без отчёта';
    EXCEPTION WHEN check_violation THEN RAISE NOTICE 'OK: %', SQLERRM;
    END;
END $$;
RESET ROLE;
DO $$
DECLARE a integer; lim numeric; dt date;
BEGIN
    SELECT b.account_id,f.revenue/2,b.issued_on INTO STRICT a,lim,dt
    FROM bank.borrower b JOIN bank.financials f USING(client_id)
    WHERE f.fiscal_year=extract(year FROM b.issued_on)-1 ORDER BY loan_id LIMIT 1;
    INSERT INTO bank.loan VALUES(-2,a,dt,lim,12,lim/12,'C');
    UPDATE bank.loan SET amount=lim-1 WHERE loan_id=-2;
    DELETE FROM bank.loan WHERE loan_id=-2;
    IF (SELECT count(DISTINCT action) FROM bank.audit_log
        WHERE relation_name='loan' AND coalesce(new_data,old_data)->>'loan_id'='-2')<>3
    THEN RAISE EXCEPTION 'Неполный аудит'; END IF;
END $$;
SET LOCAL ROLE berka_committee;
SELECT client_id, risk,bank.credit_risk(client_id) AS recalculated FROM bank.portfolio ORDER BY client_id LIMIT 3;
RESET ROLE;
SET LOCAL ROLE berka_auditor;
SELECT active_role,relation_name,action,old_data->>'amount' AS previous,new_data->>'amount' AS current_amount
FROM bank.audit_log ORDER BY event_id DESC LIMIT 4;
ROLLBACK;
