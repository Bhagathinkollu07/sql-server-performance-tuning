/* Reusable procedures and functions for common lookups, plus an audit trigger. */
USE ShopPerf;
GO

/* Inline table-valued function (fast: SQL Server can expand it into the calling query) */
CREATE OR ALTER FUNCTION dbo.fn_CustomerOrderSummary (@CustomerID INT)
RETURNS TABLE
AS RETURN
    SELECT o.CustomerID, COUNT(*) AS Orders, SUM(o.TotalAmount) AS Revenue, MAX(o.OrderDate) AS LastOrderDate
    FROM dbo.Orders o
    WHERE o.CustomerID = @CustomerID AND o.Status NOT IN ('Cancelled', 'Returned')
    GROUP BY o.CustomerID;
GO

/* Scalar function, kept on purpose to compare with the inline version in 04/05 */
CREATE OR ALTER FUNCTION dbo.fn_OrderTotal_Scalar (@OrderID INT)
RETURNS DECIMAL(12,2)
AS
BEGIN
    RETURN (SELECT SUM(Quantity * UnitPrice) FROM dbo.OrderItems WHERE OrderID = @OrderID);
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_GetCustomerOrders
    @CustomerID INT, @FromDate DATE = NULL, @ToDate DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT o.OrderID, o.OrderNumber, o.OrderDate, o.Status, o.TotalAmount
    FROM dbo.Orders o
    WHERE o.CustomerID = @CustomerID
      AND o.OrderDate >= ISNULL(@FromDate, '19000101')
      AND o.OrderDate <  DATEADD(DAY, 1, ISNULL(@ToDate, '99991230'))
    ORDER BY o.OrderDate DESC;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_GetOrderDetail @OrderNumber VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT o.OrderNumber, o.OrderDate, o.Status, p.SKU, p.ProductName, i.Quantity, i.UnitPrice,
           i.Quantity * i.UnitPrice AS LineTotal
    FROM dbo.Orders o
    JOIN dbo.OrderItems i ON i.OrderID = o.OrderID
    JOIN dbo.Products  p ON p.ProductID = i.ProductID
    WHERE o.OrderNumber = @OrderNumber;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_TopProductsByCategory @Category VARCHAR(30), @FromDate DATE, @ToDate DATE, @Top INT = 10
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP (@Top) p.ProductID, p.ProductName, SUM(i.Quantity) AS Units, SUM(i.Quantity * i.UnitPrice) AS Revenue
    FROM dbo.Orders o
    JOIN dbo.OrderItems i ON i.OrderID = o.OrderID
    JOIN dbo.Products  p ON p.ProductID = i.ProductID
    WHERE p.Category = @Category
      AND o.OrderDate >= @FromDate AND o.OrderDate < DATEADD(DAY, 1, @ToDate)
      AND o.Status NOT IN ('Cancelled', 'Returned')
    GROUP BY p.ProductID, p.ProductName
    ORDER BY Revenue DESC;
END;
GO

/* Audit trigger: records every status change on Orders */
CREATE OR ALTER TRIGGER dbo.trg_Orders_StatusAudit ON dbo.Orders
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(Status) RETURN;
    INSERT dbo.AuditLog (TableName, RecordID, Action, OldValue, NewValue)
    SELECT 'Orders', i.OrderID, 'UPDATE', d.Status, i.Status
    FROM inserted i JOIN deleted d ON d.OrderID = i.OrderID
    WHERE i.Status <> d.Status;
END;
GO

-- quick test of the trigger
-- UPDATE dbo.Orders SET Status = 'Delivered' WHERE OrderID = 1;
-- SELECT TOP 5 * FROM dbo.AuditLog ORDER BY AuditID DESC;
