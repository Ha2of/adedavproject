DO $$
DECLARE r text;
BEGIN
    FOREACH r IN ARRAY ARRAY['berka_analyst','berka_operator','berka_committee','berka_auditor'] LOOP
        IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname=r) THEN
            EXECUTE format('CREATE ROLE %I NOLOGIN',r);
        END IF;
    END LOOP;
END $$;
REVOKE ALL ON SCHEMA bank FROM PUBLIC;
REVOKE ALL ON ALL TABLES IN SCHEMA bank FROM PUBLIC,berka_analyst,berka_operator,berka_committee,berka_auditor;
REVOKE EXECUTE ON ALL FUNCTIONS IN SCHEMA bank FROM PUBLIC;
GRANT USAGE ON SCHEMA bank TO berka_analyst,berka_operator,berka_committee,berka_auditor;
GRANT SELECT ON bank.district,bank.risk_summary TO berka_analyst;
GRANT SELECT ON bank.account,bank.account_holder,bank.client TO berka_operator;
GRANT SELECT,INSERT,UPDATE ON bank.loan,bank.debt,bank.collateral TO berka_operator;
GRANT USAGE ON SEQUENCE bank.collateral_pledge_id_seq TO berka_operator;
GRANT SELECT ON bank.portfolio,bank.borrower,bank.financials,bank.debt,bank.collateral TO berka_committee;
GRANT EXECUTE ON FUNCTION bank.credit_risk(integer) TO berka_committee;
GRANT SELECT ON bank.audit_log TO berka_auditor;
