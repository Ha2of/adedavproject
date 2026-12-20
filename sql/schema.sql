BEGIN;
CREATE SCHEMA bank;

CREATE TABLE bank.district (
    district_id integer PRIMARY KEY,
    name text NOT NULL,
    region text NOT NULL
);

CREATE TABLE bank.client (
    client_id integer PRIMARY KEY,
    district_id integer NOT NULL REFERENCES bank.district
);

CREATE TABLE bank.account (
    account_id integer PRIMARY KEY,
    district_id integer NOT NULL REFERENCES bank.district,
    statement_frequency text NOT NULL,
    opened_on date NOT NULL
);

CREATE TABLE bank.account_holder (
    holder_id integer PRIMARY KEY,
    client_id integer NOT NULL REFERENCES bank.client,
    account_id integer NOT NULL REFERENCES bank.account,
    holder_type text NOT NULL,
    UNIQUE (client_id, account_id)
);

CREATE TABLE bank.card (
    card_id integer PRIMARY KEY,
    holder_id integer NOT NULL REFERENCES bank.account_holder,
    card_type text NOT NULL,
    issued_on date NOT NULL
);

CREATE TABLE bank.loan (
    loan_id integer PRIMARY KEY,
    account_id integer NOT NULL REFERENCES bank.account,
    issued_on date NOT NULL,
    amount numeric NOT NULL CHECK (amount > 0),
    term_months integer NOT NULL CHECK (term_months > 0),
    monthly_payment numeric NOT NULL CHECK (monthly_payment > 0),
    status text NOT NULL CHECK (status IN ('A','B','C','D'))
);

CREATE TABLE bank.payment_order (
    order_id integer PRIMARY KEY,
    account_id integer NOT NULL REFERENCES bank.account,
    recipient_bank text NOT NULL,
    recipient_account text NOT NULL,
    amount numeric NOT NULL CHECK (amount >= 0),
    purpose text
);

CREATE TABLE bank.account_transaction (
    transaction_id integer PRIMARY KEY,
    account_id integer NOT NULL REFERENCES bank.account,
    booked_on date NOT NULL,
    direction text NOT NULL,
    operation text,
    amount numeric NOT NULL CHECK (amount >= 0),
    balance_after numeric NOT NULL,
    purpose text,
    partner_bank text,
    partner_account text
);

COMMIT;
