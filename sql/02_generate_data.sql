/* Set-based synthetic data: 200K customers, 2K products, 1M orders, ~2.5M order items.
   Takes a few minutes on a laptop. Lower @orders for a quicker run. */
USE ShopPerf;
GO
SET NOCOUNT ON;
DECLARE @customers INT = 200000, @products INT = 2000, @orders INT = 1000000;

-- numbers table 1..N from cross joins
DROP TABLE IF EXISTS #n;
SELECT TOP (@orders) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n
INTO #n FROM sys.all_objects a CROSS JOIN sys.all_objects b CROSS JOIN sys.all_objects c;

INSERT dbo.Customers (Email, FirstName, LastName, State, CreatedAt)
SELECT CONCAT('user', n, '@example.com'), CONCAT('First', n % 5000), CONCAT('Last', n % 9000),
       CHOOSE(n % 10 + 1, 'NY','NJ','CA','TX','FL','GA','IL','PA','OH','WA'),
       DATEADD(DAY, -(n % 1500), '2025-12-31')
FROM #n WHERE n <= @customers;

INSERT dbo.Products (SKU, ProductName, Category, ListPrice, IsActive)
SELECT CONCAT('SKU-', RIGHT('00000' + CAST(n AS VARCHAR), 5)), CONCAT('Product ', n),
       CHOOSE(n % 6 + 1, 'Apparel','Footwear','Home','Electronics','Beauty','Toys'),
       CAST(5 + (ABS(CHECKSUM(NEWID())) % 50000) / 100.0 AS DECIMAL(10,2)),
       CASE WHEN n % 20 = 0 THEN 0 ELSE 1 END
FROM #n WHERE n <= @products;

INSERT dbo.Orders (CustomerID, OrderDate, Status, OrderNumber)
SELECT 1 + ABS(CHECKSUM(NEWID())) % @customers,
       DATEADD(MINUTE, -(ABS(CHECKSUM(NEWID())) % (60 * 24 * 1095)), '2025-12-31T23:59:00'),
       CHOOSE(1 + ABS(CHECKSUM(NEWID())) % 10, 'Placed','Shipped','Delivered','Delivered','Delivered',
              'Delivered','Delivered','Shipped','Cancelled','Returned'),
       CONCAT('ORD', RIGHT('000000000' + CAST(n AS VARCHAR), 9))
FROM #n;

-- 1 to 4 items per order
INSERT dbo.OrderItems (OrderID, ProductID, Quantity, UnitPrice)
SELECT o.OrderID, p.ProductID, 1 + ABS(CHECKSUM(NEWID())) % 3, p.ListPrice
FROM dbo.Orders o
CROSS APPLY (SELECT TOP (1 + o.OrderID % 4) ProductID, ListPrice
             FROM dbo.Products WHERE ProductID BETWEEN 1 + (o.OrderID * 7) % 1990 AND 10 + (o.OrderID * 7) % 1990) p;

UPDATE o SET TotalAmount = t.Total
FROM dbo.Orders o
JOIN (SELECT OrderID, SUM(Quantity * UnitPrice) AS Total FROM dbo.OrderItems GROUP BY OrderID) t ON t.OrderID = o.OrderID;

SELECT (SELECT COUNT(*) FROM dbo.Customers) AS customers, (SELECT COUNT(*) FROM dbo.Products) AS products,
       (SELECT COUNT(*) FROM dbo.Orders) AS orders, (SELECT COUNT(*) FROM dbo.OrderItems) AS order_items;
GO
