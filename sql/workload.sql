-- Локальная статистика текущего прогона без установки расширений.
CREATE TEMP TABLE workload(query_name text, elapsed_ms numeric, hits bigint, reads bigint);
DO $$
DECLARE q record; plan json; pass integer;
BEGIN
    FOR pass IN 1..3 LOOP
        FOR q IN SELECT * FROM (VALUES
          ('Выписка', 'SELECT sum(amount) FROM bank.account_transaction WHERE account_id=2378'),
          ('Риск', 'SELECT bank.credit_risk(2)'),
          ('Залог', 'SELECT loan_id,sum(valuation) FROM bank.collateral GROUP BY loan_id')
        ) AS sample(label,statement) LOOP
            EXECUTE 'EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON) '||q.statement INTO plan;
            INSERT INTO workload VALUES (q.label,(plan->0->>'Execution Time')::numeric,
                (plan->0->'Plan'->>'Shared Hit Blocks')::bigint,
                (plan->0->'Plan'->>'Shared Read Blocks')::bigint);
        END LOOP;
    END LOOP;
END $$;
SELECT query_name,count(*) AS calls,sum(elapsed_ms) AS total_ms,
       round(avg(elapsed_ms),3) AS mean_ms,sum(hits) AS hits,sum(reads) AS reads
FROM workload GROUP BY query_name ORDER BY calls DESC,total_ms DESC;
DROP TABLE workload;
