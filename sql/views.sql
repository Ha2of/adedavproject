CREATE MATERIALIZED VIEW bank.portfolio AS
SELECT b.client_id, f.fiscal_year, f.revenue, f.net_profit, count(*) AS loans,
       sum(b.amount) AS issued,
       CASE WHEN count(d.principal)=count(*) THEN sum(d.principal) END AS debt,
       bank.credit_risk(b.client_id) AS risk
FROM bank.borrower b LEFT JOIN bank.debt d USING(loan_id)
LEFT JOIN bank.financials f ON f.client_id=b.client_id AND f.fiscal_year=1998
GROUP BY b.client_id,f.fiscal_year,f.revenue,f.net_profit;
CREATE UNIQUE INDEX portfolio_client ON bank.portfolio(client_id);
CREATE VIEW bank.risk_summary AS
SELECT risk,count(*) AS clients,round(avg(debt),2) AS mean_debt,sum(issued) AS issued
FROM bank.portfolio GROUP BY risk HAVING count(*)>=5;
REFRESH MATERIALIZED VIEW bank.portfolio;
