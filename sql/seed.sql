-- Только для учебного сценария. Значения определяются ключами, повторяемы.
WITH borrowers AS (
    SELECT client_id, max(amount) AS max_loan FROM bank.borrower GROUP BY client_id
), amounts AS (
    SELECT client_id, y, round(max_loan * (2.1 + (client_id % 40) / 10.0)
         + (y-1992)*1000, 2) AS revenue
    FROM borrowers CROSS JOIN generate_series(1992,1998) y
)
INSERT INTO bank.financials
SELECT client_id, y, revenue, round(revenue*((client_id+y)%34-5)/100,2)
FROM amounts;

INSERT INTO bank.debt
SELECT loan_id, CASE status WHEN 'A' THEN 0
    ELSE round(amount*(20+loan_id%76)/100,2) END
FROM bank.loan;

INSERT INTO bank.collateral(loan_id,valuation)
SELECT loan_id, round(amount * (0.25 + (loan_id%5)*0.1),2)
FROM bank.loan CROSS JOIN generate_series(1,2)
WHERE loan_id%7 <> 0;
