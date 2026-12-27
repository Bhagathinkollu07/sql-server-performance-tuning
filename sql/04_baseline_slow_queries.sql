/* BEFORE: five common query problems. Run with 06_measure.sql to record timings,
   and turn on "Include Actual Execution Plan" (Ctrl+M) to see the scans. */
USE ShopPerf;
GO

-- Q1. Function on the column (non-SARGable): YEAR()/MONTH() stop an index seek on OrderDate
SELECT COUNT(*) AS Orders, SUM(TotalAmount) AS Revenue
FROM dbo.Orders
WHERE YEAR(OrderDate) = 2025 AND MONTH(OrderDate) = 6;

-- Q2. Lookup by a column with no index (OrderNumber) -> clustered index scan of 1M rows
SELECT OrderID, OrderDate, Status, TotalAmount
FROM dbo.Orders
WHERE OrderNumber = 'ORD000654321';

-- Q3. Customer order history: no index on the foreign key CustomerID
SELECT OrderID, OrderDate, Status, TotalAmount
FROM dbo.Orders
WHERE CustomerID = 12345
ORDER BY OrderDate DESC;

-- Q4. Scalar function called once per row
SELECT TOP (1000) o.OrderID, dbo.fn_OrderTotal_Scalar(o.OrderID) AS Total
FROM dbo.Orders o
WHERE o.OrderDate >= '2025-12-01'
ORDER BY o.OrderID;

-- Q5. Category revenue report: joins with no supporting indexes, ISNULL on the filter column
SELECT p.Category, SUM(i.Quantity * i.UnitPrice) AS Revenue
FROM dbo.OrderItems i
JOIN dbo.Orders o   ON o.OrderID = i.OrderID
JOIN dbo.Products p ON p.ProductID = i.ProductID
WHERE ISNULL(o.Status, '') <> 'Cancelled'
  AND CONVERT(DATE, o.OrderDate) BETWEEN '2025-01-01' AND '2025-03-31'
GROUP BY p.Category;
GO
