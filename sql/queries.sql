-- Q1. Пять заёмщиков с максимальной прибылью за последний год среза.
WITH balances AS (
    SELECT client_id, CASE WHEN count(*)=count(principal) THEN sum(principal) END AS debt
    FROM bank.borrower LEFT JOIN bank.debt USING(loan_id) GROUP BY client_id
)
SELECT f.client_id, f.net_profit, b.debt
FROM bank.financials f JOIN balances b USING(client_id)
WHERE fiscal_year=(SELECT max(fiscal_year) FROM bank.financials)
ORDER BY net_profit DESC, client_id LIMIT 5;

-- Q2. Суммарное покрытие ниже 80%, включая договоры без залога.
SELECT l.loan_id,l.amount,p.cover,round(100*p.cover/l.amount,2) AS pct
FROM bank.loan l CROSS JOIN LATERAL (
    SELECT coalesce(sum(valuation),0) AS cover FROM bank.collateral c WHERE c.loan_id=l.loan_id
) p WHERE p.cover < 0.8*l.amount ORDER BY l.loan_id;

-- Q3. Средние остатки после операций до выдачи завершённых кредитов.
WITH history AS (
    SELECT l.loan_id,l.status,avg(t.balance_after) AS mean_balance
    FROM bank.loan l LEFT JOIN bank.account_transaction t ON t.account_id=l.account_id
      AND t.booked_on>=l.issued_on-interval '3 months' AND t.booked_on<l.issued_on
    WHERE l.status IN ('A','B') GROUP BY l.loan_id,l.status
)
SELECT status,count(*) AS loans,count(mean_balance) AS with_history,
       round(avg(mean_balance),2) AS mean_preloan_balance
FROM history GROUP BY status ORDER BY status;

-- Q4. Суммы операций по направлениям на счёте 2378 по месяцам.
SELECT date_trunc('month',booked_on)::date AS month,direction,count(*),sum(amount)
FROM bank.account_transaction WHERE account_id=2378
GROUP BY 1,2 ORDER BY 1,2;

-- Q5. Операции с отрицательным остатком по районам за 1998 год.
SELECT a.district_id,count(*) AS events,count(DISTINCT a.account_id) AS accounts,
       min(t.balance_after) AS minimum
FROM bank.account_transaction t JOIN bank.account a USING(account_id)
WHERE t.balance_after<0 AND t.booked_on>=DATE '1998-01-01' AND t.booked_on<DATE '1999-01-01'
GROUP BY a.district_id ORDER BY events DESC,a.district_id;

-- Q6. Три крупнейшие операции по каждому счёту за последнюю неделю наблюдений.
WITH ranked AS (
    SELECT account_id,transaction_id,amount,
           row_number() OVER (PARTITION BY account_id ORDER BY amount DESC,transaction_id) AS place
    FROM bank.account_transaction WHERE booked_on BETWEEN DATE '1998-12-25' AND DATE '1998-12-31'
)
SELECT * FROM ranked WHERE place<=3 ORDER BY account_id,place;

-- Q7. Распределение крупных операций по банкам контрагентов.
SELECT partner_bank,count(*) AS events,sum(amount) AS total
FROM bank.account_transaction WHERE amount>=50000 AND partner_bank IS NOT NULL
GROUP BY partner_bank ORDER BY total DESC,partner_bank;

-- Q8. Объём кредитов и долга по группам риска.
SELECT risk,count(*) AS borrowers,sum(issued) AS issued,sum(debt) AS debt
FROM bank.portfolio GROUP BY risk ORDER BY risk;
