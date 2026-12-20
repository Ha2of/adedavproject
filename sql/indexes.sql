CREATE INDEX transaction_account_date ON bank.account_transaction(account_id,booked_on);
CREATE INDEX overdraft_date ON bank.account_transaction(booked_on,account_id) WHERE balance_after<0;
CREATE INDEX transaction_date ON bank.account_transaction(booked_on);
CREATE INDEX large_operations ON bank.account_transaction(amount,partner_bank) WHERE amount>=50000 AND partner_bank IS NOT NULL;
CREATE INDEX pledge_loan ON bank.collateral(loan_id);
