/* E-commerce database for the performance tuning exercise.
   Tables start with primary keys only, so the "before" queries show
   realistic scans. Indexes are added later in 05_indexes_and_rewrites.sql. */
IF DB_ID('ShopPerf') IS NULL CREATE DATABASE ShopPerf;
GO
USE ShopPerf;
GO
DROP TABLE IF EXISTS dbo.AuditLog, dbo.OrderItems, dbo.Orders, dbo.Products, dbo.Customers;

CREATE TABLE dbo.Customers (
    CustomerID   INT IDENTITY(1,1) CONSTRAINT PK_Customers PRIMARY KEY,
    Email        VARCHAR(120) NOT NULL,
    FirstName    VARCHAR(50)  NOT NULL,
    LastName     VARCHAR(50)  NOT NULL,
    State        CHAR(2)      NOT NULL,
    CreatedAt    DATETIME2(0) NOT NULL
);

CREATE TABLE dbo.Products (
    ProductID    INT IDENTITY(1,1) CONSTRAINT PK_Products PRIMARY KEY,
    SKU          VARCHAR(20)   NOT NULL,
    ProductName  VARCHAR(100)  NOT NULL,
    Category     VARCHAR(30)   NOT NULL,
    ListPrice    DECIMAL(10,2) NOT NULL,
    IsActive     BIT           NOT NULL DEFAULT 1
);

CREATE TABLE dbo.Orders (
    OrderID      INT IDENTITY(1,1) CONSTRAINT PK_Orders PRIMARY KEY,
    CustomerID   INT          NOT NULL CONSTRAINT FK_Orders_Customers REFERENCES dbo.Customers(CustomerID),
    OrderDate    DATETIME2(0) NOT NULL,
    Status       VARCHAR(12)  NOT NULL,      -- Placed, Shipped, Delivered, Cancelled, Returned
    OrderNumber  VARCHAR(20)  NOT NULL,
    TotalAmount  DECIMAL(12,2) NOT NULL DEFAULT 0
);

CREATE TABLE dbo.OrderItems (
    OrderItemID  INT IDENTITY(1,1) CONSTRAINT PK_OrderItems PRIMARY KEY,
    OrderID      INT           NOT NULL CONSTRAINT FK_OrderItems_Orders REFERENCES dbo.Orders(OrderID),
    ProductID    INT           NOT NULL CONSTRAINT FK_OrderItems_Products REFERENCES dbo.Products(ProductID),
    Quantity     INT           NOT NULL CHECK (Quantity > 0),
    UnitPrice    DECIMAL(10,2) NOT NULL
);

CREATE TABLE dbo.AuditLog (
    AuditID      BIGINT IDENTITY(1,1) PRIMARY KEY,
    TableName    SYSNAME      NOT NULL,
    RecordID     INT          NOT NULL,
    Action       VARCHAR(10)  NOT NULL,
    OldValue     NVARCHAR(200) NULL,
    NewValue     NVARCHAR(200) NULL,
    ChangedBy    SYSNAME      NOT NULL DEFAULT SUSER_SNAME(),
    ChangedAt    DATETIME2(0) NOT NULL DEFAULT SYSDATETIME()
);
GO

/* Turn on Query Store so query performance is recorded over time */
ALTER DATABASE ShopPerf SET QUERY_STORE = ON;
ALTER DATABASE ShopPerf SET QUERY_STORE (OPERATION_MODE = READ_WRITE, QUERY_CAPTURE_MODE = ALL);
GO
