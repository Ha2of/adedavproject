-- Доступ владельца. Счётчики накопительные, зависят от времени сброса.
SELECT relname,n_live_tup,seq_scan,idx_scan,n_tup_ins,n_tup_upd,n_tup_del,
       pg_size_pretty(pg_table_size(relid)) AS heap,
       pg_size_pretty(pg_indexes_size(relid)) AS indexes,
       pg_size_pretty(pg_total_relation_size(relid)) AS total
FROM pg_stat_user_tables WHERE schemaname='bank' ORDER BY pg_total_relation_size(relid) DESC;
SELECT indexrelname,idx_scan,idx_tup_read,idx_tup_fetch,pg_size_pretty(pg_relation_size(indexrelid))
FROM pg_stat_user_indexes WHERE schemaname='bank' ORDER BY idx_scan DESC;
SELECT relname,heap_blks_read,heap_blks_hit,idx_blks_read,idx_blks_hit
FROM pg_statio_user_tables WHERE schemaname='bank' ORDER BY heap_blks_read DESC;
-- Для глобальной статистики предварительно загрузите расширение по инструкции README.
SELECT EXISTS(SELECT FROM pg_extension WHERE extname='pg_stat_statements') AS has_stats \gset
\if :has_stats
SELECT calls,total_exec_time,mean_exec_time,shared_blks_read,query
FROM pg_stat_statements WHERE dbid=(SELECT oid FROM pg_database WHERE datname=current_database())
ORDER BY calls DESC LIMIT 10;
SELECT calls,total_exec_time,mean_exec_time,shared_blks_hit,query
FROM pg_stat_statements WHERE dbid=(SELECT oid FROM pg_database WHERE datname=current_database())
ORDER BY total_exec_time DESC LIMIT 10;
\else
\echo pg_stat_statements unavailable
\endif
