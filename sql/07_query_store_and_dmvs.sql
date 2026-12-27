/* Monitoring: find the slowest queries with Query Store and DMVs. */
USE ShopPerf;
GO

-- Top 10 queries by average duration (Query Store)
SELECT TOP (10)
       q.query_id, LEFT(qt.query_sql_text, 120) AS query_text,
       SUM(rs.count_executions)                 AS executions,
       CAST(AVG(rs.avg_duration) / 1000.0 AS DECIMAL(10,1))  AS avg_duration_ms,
       CAST(AVG(rs.avg_logical_io_reads) AS BIGINT)            AS avg_logical_reads
FROM sys.query_store_query q
JOIN sys.query_store_query_text qt ON qt.query_text_id = q.query_text_id
JOIN sys.query_store_plan p        ON p.query_id = q.query_id
JOIN sys.query_store_runtime_stats rs ON rs.plan_id = p.plan_id
GROUP BY q.query_id, qt.query_sql_text
ORDER BY avg_duration_ms DESC;

-- Top 10 cached queries by total logical reads (DMV)
SELECT TOP (10)
       qs.execution_count,
       qs.total_logical_reads / qs.execution_count        AS avg_logical_reads,
       qs.total_elapsed_time / qs.execution_count / 1000  AS avg_elapsed_ms,
       SUBSTRING(st.text, qs.statement_start_offset / 2 + 1,
                 (CASE qs.statement_end_offset WHEN -1 THEN DATALENGTH(st.text)
                       ELSE qs.statement_end_offset END - qs.statement_start_offset) / 2 + 1) AS statement_text
FROM sys.dm_exec_query_stats qs
CROSS APPLY sys.dm_exec_sql_text(qs.sql_handle) st
ORDER BY qs.total_logical_reads DESC;

-- Indexes SQL Server thinks are missing
SELECT TOP (10) d.statement AS table_name, d.equality_columns, d.inequality_columns, d.included_columns,
       s.user_seeks, CAST(s.avg_user_impact AS DECIMAL(5,1)) AS avg_impact_pct
FROM sys.dm_db_missing_index_details d
JOIN sys.dm_db_missing_index_groups g ON g.index_handle = d.index_handle
JOIN sys.dm_db_missing_index_group_stats s ON s.group_handle = g.index_group_handle
ORDER BY s.user_seeks * s.avg_user_impact DESC;

-- How the new indexes are used (seeks vs scans)
SELECT OBJECT_NAME(i.object_id) AS table_name, i.name AS index_name,
       us.user_seeks, us.user_scans, us.user_lookups, us.user_updates
FROM sys.indexes i
LEFT JOIN sys.dm_db_index_usage_stats us ON us.object_id = i.object_id AND us.index_id = i.index_id AND us.database_id = DB_ID()
WHERE OBJECTPROPERTY(i.object_id, 'IsUserTable') = 1 AND i.name IS NOT NULL
ORDER BY table_name, index_name;
GO
