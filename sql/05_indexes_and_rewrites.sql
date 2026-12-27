/* AFTER: indexes plus rewritten queries. Compare each query with the same
   number in 04_baseline_slow_queries.sql. */
USE ShopPerf;
GO

/* ---------- indexes ---------- */
CREATE INDEX IX_Orders_OrderDate   ON dbo.Orders (OrderDate) INCLUDE (TotalAmount, Status);
CREATE UNIQUE INDEX UX_Orders_OrderNumber ON dbo.Orders (OrderNumber);
CREATE INDEX IX_Orders_Customer_Date ON dbo.Orders (CustomerID, OrderDate DESC) INCLUDE (Status, TotalAmount);
CREATE INDEX IX_OrderItems_OrderID ON dbo.OrderItems (OrderID) INCLUDE (ProductID, Quantity, UnitPrice);
CREATE INDEX IX_OrderItems_ProductID ON dbo.OrderItems (ProductID);
GO

-- Q1. Date range instead of functions on the column (SARGable -> index seek)
SELECT COUNT(*) AS Orders, SUM(TotalAmount) AS Revenue
FROM dbo.Orders
WHERE OrderDate >= '2025-06-01' AND OrderDate < '2025-07-01';

-- Q2. Same query, now an index seek on UX_Orders_OrderNumber
SELECT OrderID, OrderDate, Status, TotalAmount
FROM dbo.Orders
WHERE OrderNumber = 'ORD000654321';

-- Q3. Same query, now a seek on (CustomerID, OrderDate DESC); the index order also removes the sort
SELECT OrderID, OrderDate, Status, TotalAmount
FROM dbo.Orders
WHERE CustomerID = 12345
ORDER BY OrderDate DESC;

-- Q4. Set-based join instead of a per-row scalar function
SELECT TOP (1000) o.OrderID, t.Total
FROM dbo.Orders o
CROSS APPLY (SELECT SUM(i.Quantity * i.UnitPrice) AS Total
             FROM dbo.OrderItems i WHERE i.OrderID = o.OrderID) t
WHERE o.OrderDate >= '2025-12-01'
ORDER BY o.OrderID;

-- Q5. Plain predicates on the raw columns (Status is NOT NULL, so ISNULL was not needed)
SELECT p.Category, SUM(i.Quantity * i.UnitPrice) AS Revenue
FROM dbo.Orders o
JOIN dbo.OrderItems i ON i.OrderID = o.OrderID
JOIN dbo.Products p   ON p.ProductID = i.ProductID
WHERE o.Status <> 'Cancelled'
  AND o.OrderDate >= '2025-01-01' AND o.OrderDate < '2025-04-01'
GROUP BY p.Category;
GO
