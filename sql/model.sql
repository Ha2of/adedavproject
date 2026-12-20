-- Исторический срез на конец 1998 г. Дополнительные поля моделируются.
CREATE UNIQUE INDEX one_owner ON bank.account_holder(account_id) WHERE holder_type='OWNER';
CREATE TABLE bank.financials (
    client_id integer REFERENCES bank.client,
    fiscal_year integer CHECK (fiscal_year BETWEEN 1900 AND 2100),
    revenue numeric(18,2) NOT NULL CHECK (revenue > 0),
    net_profit numeric(18,2) NOT NULL,
    PRIMARY KEY (client_id, fiscal_year)
);
CREATE TABLE bank.collateral (
    pledge_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    loan_id integer NOT NULL REFERENCES bank.loan,
    valuation numeric(18,2) NOT NULL CHECK (valuation > 0)
);
CREATE TABLE bank.debt (
    loan_id integer PRIMARY KEY REFERENCES bank.loan,
    principal numeric(18,2) NOT NULL CHECK (principal >= 0)
);
CREATE TABLE bank.audit_log (
    event_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    happened_at timestamptz NOT NULL DEFAULT clock_timestamp(),
    login_name text NOT NULL,
    active_role text NOT NULL,
    relation_name text NOT NULL,
    action text NOT NULL CHECK (action IN ('INSERT','UPDATE','DELETE')),
    old_data jsonb,
    new_data jsonb
);
CREATE VIEW bank.borrower AS
SELECT h.client_id, l.*
FROM bank.loan l JOIN bank.account_holder h USING(account_id)
WHERE h.holder_type='OWNER';
