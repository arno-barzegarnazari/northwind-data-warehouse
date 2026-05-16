-- ============================================================
-- DS206 Group Project 2
-- File: staging_raw_table_creation.sql
-- Description: Creates all staging (raw) tables in ORDER_DDS
--              Each table has a staging_raw_id_sk IDENTITY column
-- ============================================================

USE ORDER_DDS;
GO

-- --------------------------------------------------------
-- Staging: Categories
-- --------------------------------------------------------
IF OBJECT_ID('dbo.staging_raw_Categories', 'U') IS NOT NULL
    DROP TABLE dbo.staging_raw_Categories;
GO

CREATE TABLE dbo.staging_raw_Categories (
    staging_raw_id_sk   INT IDENTITY(1,1) PRIMARY KEY,
    CategoryID          INT             NOT NULL,
    CategoryName        NVARCHAR(50)    NULL,
    Description         NVARCHAR(255)   NULL,
    inserted_at         DATETIME        DEFAULT GETDATE()
);
GO

-- --------------------------------------------------------
-- Staging: Customers
-- --------------------------------------------------------
IF OBJECT_ID('dbo.staging_raw_Customers', 'U') IS NOT NULL
    DROP TABLE dbo.staging_raw_Customers;
GO

CREATE TABLE dbo.staging_raw_Customers (
    staging_raw_id_sk   INT IDENTITY(1,1) PRIMARY KEY,
    CustomerID          NCHAR(5)        NOT NULL,
    CompanyName         NVARCHAR(100)   NULL,
    ContactName         NVARCHAR(100)   NULL,
    ContactTitle        NVARCHAR(100)   NULL,
    Address             NVARCHAR(200)   NULL,
    City                NVARCHAR(50)    NULL,
    Region              NVARCHAR(50)    NULL,
    PostalCode          NVARCHAR(20)    NULL,
    Country             NVARCHAR(50)    NULL,
    Phone               NVARCHAR(30)    NULL,
    Fax                 NVARCHAR(30)    NULL,
    inserted_at         DATETIME        DEFAULT GETDATE()
);
GO

-- --------------------------------------------------------
-- Staging: Employees
-- --------------------------------------------------------
IF OBJECT_ID('dbo.staging_raw_Employees', 'U') IS NOT NULL
    DROP TABLE dbo.staging_raw_Employees;
GO

CREATE TABLE dbo.staging_raw_Employees (
    staging_raw_id_sk   INT IDENTITY(1,1) PRIMARY KEY,
    EmployeeID          INT             NOT NULL,
    LastName            NVARCHAR(50)    NULL,
    FirstName           NVARCHAR(50)    NULL,
    Title               NVARCHAR(100)   NULL,
    TitleOfCourtesy     NVARCHAR(25)    NULL,
    BirthDate           DATE            NULL,
    HireDate            DATE            NULL,
    Address             NVARCHAR(200)   NULL,
    City                NVARCHAR(50)    NULL,
    Region              NVARCHAR(50)    NULL,
    PostalCode          NVARCHAR(20)    NULL,
    Country             NVARCHAR(50)    NULL,
    HomePhone           NVARCHAR(30)    NULL,
    Extension           NVARCHAR(10)    NULL,
    Notes               NVARCHAR(MAX)   NULL,
    ReportsTo           INT             NULL,
    PhotoPath           NVARCHAR(255)   NULL,
    inserted_at         DATETIME        DEFAULT GETDATE()
);
GO

-- --------------------------------------------------------
-- Staging: Order Details
-- --------------------------------------------------------
IF OBJECT_ID('dbo.staging_raw_OrderDetails', 'U') IS NOT NULL
    DROP TABLE dbo.staging_raw_OrderDetails;
GO

CREATE TABLE dbo.staging_raw_OrderDetails (
    staging_raw_id_sk   INT IDENTITY(1,1) PRIMARY KEY,
    OrderID             INT             NOT NULL,
    ProductID           INT             NOT NULL,
    UnitPrice           DECIMAL(10,2)   NULL,
    Quantity            SMALLINT        NULL,
    Discount            FLOAT           NULL,
    inserted_at         DATETIME        DEFAULT GETDATE()
);
GO

-- --------------------------------------------------------
-- Staging: Orders
-- --------------------------------------------------------
IF OBJECT_ID('dbo.staging_raw_Orders', 'U') IS NOT NULL
    DROP TABLE dbo.staging_raw_Orders;
GO

CREATE TABLE dbo.staging_raw_Orders (
    staging_raw_id_sk   INT IDENTITY(1,1) PRIMARY KEY,
    OrderID             INT             NOT NULL,
    CustomerID          NCHAR(5)        NULL,
    EmployeeID          INT             NULL,
    OrderDate           DATE            NULL,
    RequiredDate        DATE            NULL,
    ShippedDate         DATE            NULL,
    ShipVia             INT             NULL,
    Freight             DECIMAL(10,2)   NULL,
    ShipName            NVARCHAR(100)   NULL,
    ShipAddress         NVARCHAR(200)   NULL,
    ShipCity            NVARCHAR(50)    NULL,
    ShipRegion          NVARCHAR(50)    NULL,
    ShipPostalCode      NVARCHAR(20)    NULL,
    ShipCountry         NVARCHAR(50)    NULL,
    TerritoryID         NVARCHAR(20)    NULL,
    inserted_at         DATETIME        DEFAULT GETDATE()
);
GO

-- --------------------------------------------------------
-- Staging: Products
-- --------------------------------------------------------
IF OBJECT_ID('dbo.staging_raw_Products', 'U') IS NOT NULL
    DROP TABLE dbo.staging_raw_Products;
GO

CREATE TABLE dbo.staging_raw_Products (
    staging_raw_id_sk   INT IDENTITY(1,1) PRIMARY KEY,
    ProductID           INT             NOT NULL,
    ProductName         NVARCHAR(100)   NULL,
    SupplierID          INT             NULL,
    CategoryID          INT             NULL,
    QuantityPerUnit     NVARCHAR(50)    NULL,
    UnitPrice           DECIMAL(10,2)   NULL,
    UnitsInStock        SMALLINT        NULL,
    UnitsOnOrder        SMALLINT        NULL,
    ReorderLevel        SMALLINT        NULL,
    Discontinued        BIT             NULL,
    inserted_at         DATETIME        DEFAULT GETDATE()
);
GO

-- --------------------------------------------------------
-- Staging: Region
-- --------------------------------------------------------
IF OBJECT_ID('dbo.staging_raw_Region', 'U') IS NOT NULL
    DROP TABLE dbo.staging_raw_Region;
GO

CREATE TABLE dbo.staging_raw_Region (
    staging_raw_id_sk   INT IDENTITY(1,1) PRIMARY KEY,
    RegionID            INT             NOT NULL,
    RegionDescription   NVARCHAR(100)   NULL,
    inserted_at         DATETIME        DEFAULT GETDATE()
);
GO

-- --------------------------------------------------------
-- Staging: Shippers
-- --------------------------------------------------------
IF OBJECT_ID('dbo.staging_raw_Shippers', 'U') IS NOT NULL
    DROP TABLE dbo.staging_raw_Shippers;
GO

CREATE TABLE dbo.staging_raw_Shippers (
    staging_raw_id_sk   INT IDENTITY(1,1) PRIMARY KEY,
    ShipperID           INT             NOT NULL,
    CompanyName         NVARCHAR(100)   NULL,
    Phone               NVARCHAR(30)    NULL,
    inserted_at         DATETIME        DEFAULT GETDATE()
);
GO

-- --------------------------------------------------------
-- Staging: Suppliers
-- --------------------------------------------------------
IF OBJECT_ID('dbo.staging_raw_Suppliers', 'U') IS NOT NULL
    DROP TABLE dbo.staging_raw_Suppliers;
GO

CREATE TABLE dbo.staging_raw_Suppliers (
    staging_raw_id_sk   INT IDENTITY(1,1) PRIMARY KEY,
    SupplierID          INT             NOT NULL,
    CompanyName         NVARCHAR(100)   NULL,
    ContactName         NVARCHAR(100)   NULL,
    ContactTitle        NVARCHAR(100)   NULL,
    Address             NVARCHAR(200)   NULL,
    City                NVARCHAR(50)    NULL,
    Region              NVARCHAR(50)    NULL,
    PostalCode          NVARCHAR(20)    NULL,
    Country             NVARCHAR(50)    NULL,
    Phone               NVARCHAR(30)    NULL,
    Fax                 NVARCHAR(30)    NULL,
    HomePage            NVARCHAR(255)   NULL,
    inserted_at         DATETIME        DEFAULT GETDATE()
);
GO

-- --------------------------------------------------------
-- Staging: Territories
-- --------------------------------------------------------
IF OBJECT_ID('dbo.staging_raw_Territories', 'U') IS NOT NULL
    DROP TABLE dbo.staging_raw_Territories;
GO

CREATE TABLE dbo.staging_raw_Territories (
    staging_raw_id_sk   INT IDENTITY(1,1) PRIMARY KEY,
    TerritoryID         NVARCHAR(20)    NOT NULL,
    TerritoryDescription NVARCHAR(100)  NULL,
    RegionID            INT             NULL,
    inserted_at         DATETIME        DEFAULT GETDATE()
);
GO

PRINT 'All staging raw tables created successfully.';
GO
