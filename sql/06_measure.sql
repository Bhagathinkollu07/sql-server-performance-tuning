/* Measure each query: run it 5 times and store CPU time, elapsed time and
   logical reads from sys.dm_exec_query_stats. Run once before
   05_indexes_and_rewrites.sql with @Phase = 'before', and once after with
   @Phase = 'after'. Then copy the summary into results/benchmark_results.md.

   Also useful while testing by hand:
       SET STATISTICS IO, TIME ON;   -- prints reads and ms in the Messages tab
*/
USE ShopPerf;
GO
IF OBJECT_ID('dbo.PerfResults') IS NULL
    CREATE TABLE dbo.PerfResults (
        Phase VARCHAR(10), QueryName VARCHAR(10), RunNo INT,
        ElapsedMs INT, CpuMs INT, LogicalReads BIGINT, CapturedAt DATETIME2 DEFAULT SYSDATETIME());
GO

CREATE OR ALTER PROCEDURE dbo.usp_MeasureQuery @Phase VARCHAR(10), @QueryName VARCHAR(10), @Sql NVARCHAR(MAX), @Runs INT = 5
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @i INT = 1, @t0 DATETIME2, @cpu0 INT, @reads0 BIGINT;
    WHILE @i <= @Runs
    BEGIN
        SELECT @cpu0 = cpu_time, @reads0 = logical_reads FROM sys.dm_exec_requests WHERE session_id = @@SPID;
        SET @t0 = SYSDATETIME();
        EXEC sp_executesql @Sql;
        INSERT dbo.PerfResults (Phase, QueryName, RunNo, ElapsedMs, CpuMs, LogicalReads)
        SELECT @Phase, @QueryName, @i, DATEDIFF(MILLISECOND, @t0, SYSDATETIME()),
               cpu_time - @cpu0, logical_reads - @reads0
        FROM sys.dm_exec_requests WHERE session_id = @@SPID;
        SET @i = @i + 1;
    END
END;
GO

/* Example for the "before" phase. For "after", change @Phase and paste the Q1-Q5 text from 05. */
DECLARE @Phase VARCHAR(10) = 'before';
EXEC dbo.usp_MeasureQuery @Phase, 'Q1', N'SELECT COUNT(*), SUM(TotalAmount) FROM dbo.Orders WHERE YEAR(OrderDate) = 2025 AND MONTH(OrderDate) = 6;';
EXEC dbo.usp_MeasureQuery @Phase, 'Q2', N'SELECT OrderID, OrderDate, Status, TotalAmount FROM dbo.Orders WHERE OrderNumber = ''ORD000654321'';';
EXEC dbo.usp_MeasureQuery @Phase, 'Q3', N'SELECT OrderID, OrderDate, Status, TotalAmount FROM dbo.Orders WHERE CustomerID = 12345 ORDER BY OrderDate DESC;';
EXEC dbo.usp_MeasureQuery @Phase, 'Q4', N'SELECT TOP (1000) o.OrderID, dbo.fn_OrderTotal_Scalar(o.OrderID) FROM dbo.Orders o WHERE o.OrderDate >= ''2025-12-01'' ORDER BY o.OrderID;';
EXEC dbo.usp_MeasureQuery @Phase, 'Q5', N'SELECT p.Category, SUM(i.Quantity * i.UnitPrice) FROM dbo.OrderItems i JOIN dbo.Orders o ON o.OrderID = i.OrderID JOIN dbo.Products p ON p.ProductID = i.ProductID WHERE ISNULL(o.Status, '''') <> ''Cancelled'' AND CONVERT(DATE, o.OrderDate) BETWEEN ''2025-01-01'' AND ''2025-03-31'' GROUP BY p.Category;';
GO

/* Summary: average of runs 2-5 (run 1 warms the cache) */
SELECT QueryName,
       AVG(CASE WHEN Phase = 'before' THEN ElapsedMs END)    AS BeforeMs,
       AVG(CASE WHEN Phase = 'after'  THEN ElapsedMs END)    AS AfterMs,
       AVG(CASE WHEN Phase = 'before' THEN LogicalReads END) AS BeforeReads,
       AVG(CASE WHEN Phase = 'after'  THEN LogicalReads END) AS AfterReads
FROM dbo.PerfResults
WHERE RunNo > 1
GROUP BY QueryName
ORDER BY QueryName;
GO
