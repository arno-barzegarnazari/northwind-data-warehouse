-- ============================================================
-- DS206 Group Project 2
-- File: dimenional_db_table_creation.sql
-- Description: Creates all dimension and fact tables in ORDER_DDS
--              Applies SCD types as specified for Group 2 / 4:
--                DimCategories  - SCD1
--                DimCustomers   - SCD2
--                DimEmployees   - SCD1 with delete
--                DimProducts    - SCD2 with delete (closing)
--                DimRegion      - SCD4
--                DimShippers    - SCD1 with delete
--                DimSuppliers   - SCD3 (one attribute: ContactName, current & prior)
--                DimTerritories - SCD4
--                FactOrders     - INSERT
-- ============================================================

USE ORDER_DDS;
GO

-- ============================================================
-- Dim_SOR  (Source of Record – one row per staging raw table)
-- ============================================================
IF OBJECT_ID('dbo.Dim_SOR', 'U') IS NOT NULL DROP TABLE dbo.Dim_SOR;
GO
CREATE TABLE dbo.Dim_SOR (
    SOR_SK          INT IDENTITY(1,1) PRIMARY KEY,
    StagingTableName NVARCHAR(100) NOT NULL
);
GO

INSERT INTO dbo.Dim_SOR (StagingTableName) VALUES
    ('staging_raw_Categories'),
    ('staging_raw_Customers'),
    ('staging_raw_Employees'),
    ('staging_raw_OrderDetails'),
    ('staging_raw_Orders'),
    ('staging_raw_Products'),
    ('staging_raw_Region'),
    ('staging_raw_Shippers'),
    ('staging_raw_Suppliers'),
    ('staging_raw_Territories');
GO

-- ============================================================
-- DimCategories  –  SCD Type 1 (pure overwrite, no delete flag)
-- ============================================================
IF OBJECT_ID('dbo.DimCategories', 'U') IS NOT NULL DROP TABLE dbo.DimCategories;
GO
CREATE TABLE dbo.DimCategories (
    Category_SK         INT IDENTITY(1,1) PRIMARY KEY,
    CategoryID_NK       INT             NOT NULL,   -- natural key
    CategoryName        NVARCHAR(50)    NULL,
    Description         NVARCHAR(255)   NULL,
    -- SOR traceability
    SOR_SK              INT             NOT NULL,
    staging_raw_id_nk   INT             NOT NULL,
    -- audit
    InsertedDate        DATETIME        NOT NULL DEFAULT GETDATE(),
    UpdatedDate         DATETIME        NULL,
    CONSTRAINT FK_DimCategories_SOR FOREIGN KEY (SOR_SK) REFERENCES dbo.Dim_SOR(SOR_SK)
);
GO

-- ============================================================
-- DimCustomers  –  SCD Type 2
-- ============================================================
IF OBJECT_ID('dbo.DimCustomers', 'U') IS NOT NULL DROP TABLE dbo.DimCustomers;
GO
CREATE TABLE dbo.DimCustomers (
    Customer_SK         INT IDENTITY(1,1) PRIMARY KEY,
    CustomerID_NK       NCHAR(5)        NOT NULL,   -- natural key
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
    -- SOR traceability
    SOR_SK              INT             NOT NULL,
    staging_raw_id_nk   INT             NOT NULL,
    -- SCD2 versioning
    EffectiveStartDate  DATETIME        NOT NULL DEFAULT GETDATE(),
    EffectiveEndDate    DATETIME        NULL,
    IsCurrent           BIT             NOT NULL DEFAULT 1,
    CONSTRAINT FK_DimCustomers_SOR FOREIGN KEY (SOR_SK) REFERENCES dbo.Dim_SOR(SOR_SK)
);
GO

-- ============================================================
-- DimEmployees  –  SCD Type 1 with Logical Delete
-- ============================================================
IF OBJECT_ID('dbo.DimEmployees', 'U') IS NOT NULL DROP TABLE dbo.DimEmployees;
GO
CREATE TABLE dbo.DimEmployees (
    Employee_SK         INT IDENTITY(1,1) PRIMARY KEY,
    EmployeeID_NK       INT             NOT NULL,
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
    -- SOR traceability
    SOR_SK              INT             NOT NULL,
    staging_raw_id_nk   INT             NOT NULL,
    -- SCD1 delete flag
    IsDeleted           BIT             NOT NULL DEFAULT 0,
    DeletedDate         DATETIME        NULL,
    -- audit
    InsertedDate        DATETIME        NOT NULL DEFAULT GETDATE(),
    UpdatedDate         DATETIME        NULL,
    CONSTRAINT FK_DimEmployees_SOR FOREIGN KEY (SOR_SK) REFERENCES dbo.Dim_SOR(SOR_SK)
);
GO

-- ============================================================
-- DimProducts  –  SCD Type 2 with Logical Delete (closing)
-- ============================================================
IF OBJECT_ID('dbo.DimProducts', 'U') IS NOT NULL DROP TABLE dbo.DimProducts;
GO
CREATE TABLE dbo.DimProducts (
    Product_SK          INT IDENTITY(1,1) PRIMARY KEY,
    ProductID_NK        INT             NOT NULL,
    ProductName         NVARCHAR(100)   NULL,
    SupplierID          INT             NULL,
    CategoryID          INT             NULL,
    QuantityPerUnit     NVARCHAR(50)    NULL,
    UnitPrice           DECIMAL(10,2)   NULL,
    UnitsInStock        SMALLINT        NULL,
    UnitsOnOrder        SMALLINT        NULL,
    ReorderLevel        SMALLINT        NULL,
    Discontinued        BIT             NULL,
    -- SOR traceability
    SOR_SK              INT             NOT NULL,
    staging_raw_id_nk   INT             NOT NULL,
    -- SCD2 versioning + delete closing
    EffectiveStartDate  DATETIME        NOT NULL DEFAULT GETDATE(),
    EffectiveEndDate    DATETIME        NULL,
    IsCurrent           BIT             NOT NULL DEFAULT 1,
    IsDeleted           BIT             NOT NULL DEFAULT 0,
    CONSTRAINT FK_DimProducts_SOR FOREIGN KEY (SOR_SK) REFERENCES dbo.Dim_SOR(SOR_SK)
);
GO

-- ============================================================
-- DimRegion  –  SCD Type 4
--   Main table holds current values; history table holds prior rows.
-- ============================================================
IF OBJECT_ID('dbo.DimRegion_History', 'U') IS NOT NULL DROP TABLE dbo.DimRegion_History;
IF OBJECT_ID('dbo.DimRegion', 'U') IS NOT NULL DROP TABLE dbo.DimRegion;
GO

CREATE TABLE dbo.DimRegion (
    Region_SK           INT IDENTITY(1,1) PRIMARY KEY,
    RegionID_NK         INT             NOT NULL,
    RegionDescription   NVARCHAR(100)   NULL,
    -- SOR traceability
    SOR_SK              INT             NOT NULL,
    staging_raw_id_nk   INT             NOT NULL,
    -- audit
    InsertedDate        DATETIME        NOT NULL DEFAULT GETDATE(),
    UpdatedDate         DATETIME        NULL,
    CONSTRAINT FK_DimRegion_SOR FOREIGN KEY (SOR_SK) REFERENCES dbo.Dim_SOR(SOR_SK)
);
GO

CREATE TABLE dbo.DimRegion_History (
    RegionHistory_SK    INT IDENTITY(1,1) PRIMARY KEY,
    Region_SK           INT             NOT NULL,
    RegionID_NK         INT             NOT NULL,
    RegionDescription   NVARCHAR(100)   NULL,
    SOR_SK              INT             NOT NULL,
    staging_raw_id_nk   INT             NOT NULL,
    ArchivedDate        DATETIME        NOT NULL DEFAULT GETDATE(),
    CONSTRAINT FK_DimRegionHistory_Main FOREIGN KEY (Region_SK) REFERENCES dbo.DimRegion(Region_SK),
    CONSTRAINT FK_DimRegionHistory_SOR  FOREIGN KEY (SOR_SK)    REFERENCES dbo.Dim_SOR(SOR_SK)
);
GO

-- ============================================================
-- DimShippers  –  SCD Type 1 with Logical Delete
-- ============================================================
IF OBJECT_ID('dbo.DimShippers', 'U') IS NOT NULL DROP TABLE dbo.DimShippers;
GO
CREATE TABLE dbo.DimShippers (
    Shipper_SK          INT IDENTITY(1,1) PRIMARY KEY,
    ShipperID_NK        INT             NOT NULL,
    CompanyName         NVARCHAR(100)   NULL,
    Phone               NVARCHAR(30)    NULL,
    -- SOR traceability
    SOR_SK              INT             NOT NULL,
    staging_raw_id_nk   INT             NOT NULL,
    -- SCD1 delete flag
    IsDeleted           BIT             NOT NULL DEFAULT 0,
    DeletedDate         DATETIME        NULL,
    -- audit
    InsertedDate        DATETIME        NOT NULL DEFAULT GETDATE(),
    UpdatedDate         DATETIME        NULL,
    CONSTRAINT FK_DimShippers_SOR FOREIGN KEY (SOR_SK) REFERENCES dbo.Dim_SOR(SOR_SK)
);
GO

-- ============================================================
-- DimSuppliers  –  SCD Type 3 (one tracked attribute: ContactName)
--   Keeps current and prior value of ContactName in the same row.
-- ============================================================
IF OBJECT_ID('dbo.DimSuppliers_History', 'U') IS NOT NULL DROP TABLE dbo.DimSuppliers_History;
IF OBJECT_ID('dbo.DimSuppliers', 'U') IS NOT NULL DROP TABLE dbo.DimSuppliers;
GO

CREATE TABLE dbo.DimSuppliers (
    Supplier_SK                 INT IDENTITY(1,1) PRIMARY KEY,
    SupplierID_NK               INT             NOT NULL,
    CompanyName                 NVARCHAR(100)   NULL,
    ContactName_Current         NVARCHAR(100)   NULL,   -- SCD3: current value
    ContactName_Prior           NVARCHAR(100)   NULL,   -- SCD3: previous value
    ContactTitle                NVARCHAR(100)   NULL,
    Address                     NVARCHAR(200)   NULL,
    City                        NVARCHAR(50)    NULL,
    Region                      NVARCHAR(50)    NULL,
    PostalCode                  NVARCHAR(20)    NULL,
    Country                     NVARCHAR(50)    NULL,
    Phone                       NVARCHAR(30)    NULL,
    Fax                         NVARCHAR(30)    NULL,
    HomePage                    NVARCHAR(255)   NULL,
    -- SOR traceability
    SOR_SK                      INT             NOT NULL,
    staging_raw_id_nk           INT             NOT NULL,
    -- audit
    InsertedDate                DATETIME        NOT NULL DEFAULT GETDATE(),
    UpdatedDate                 DATETIME        NULL,
    CONSTRAINT FK_DimSuppliers_SOR FOREIGN KEY (SOR_SK) REFERENCES dbo.Dim_SOR(SOR_SK)
);
GO

-- ============================================================
-- DimTerritories  –  SCD Type 4
--   Main table holds current values; history table holds prior rows.
-- ============================================================
IF OBJECT_ID('dbo.DimTerritories_History', 'U') IS NOT NULL DROP TABLE dbo.DimTerritories_History;
IF OBJECT_ID('dbo.DimTerritories', 'U') IS NOT NULL DROP TABLE dbo.DimTerritories;
GO

CREATE TABLE dbo.DimTerritories (
    Territory_SK            INT IDENTITY(1,1) PRIMARY KEY,
    TerritoryID_NK          NVARCHAR(20)    NOT NULL,
    TerritoryDescription    NVARCHAR(100)   NULL,
    RegionID                INT             NULL,
    -- SOR traceability
    SOR_SK                  INT             NOT NULL,
    staging_raw_id_nk       INT             NOT NULL,
    -- audit
    InsertedDate            DATETIME        NOT NULL DEFAULT GETDATE(),
    UpdatedDate             DATETIME        NULL,
    CONSTRAINT FK_DimTerritories_SOR FOREIGN KEY (SOR_SK) REFERENCES dbo.Dim_SOR(SOR_SK)
);
GO

CREATE TABLE dbo.DimTerritories_History (
    TerritoryHistory_SK     INT IDENTITY(1,1) PRIMARY KEY,
    Territory_SK            INT             NOT NULL,
    TerritoryID_NK          NVARCHAR(20)    NOT NULL,
    TerritoryDescription    NVARCHAR(100)   NULL,
    RegionID                INT             NULL,
    SOR_SK                  INT             NOT NULL,
    staging_raw_id_nk       INT             NOT NULL,
    ArchivedDate            DATETIME        NOT NULL DEFAULT GETDATE(),
    CONSTRAINT FK_DimTerritoriesHistory_Main FOREIGN KEY (Territory_SK) REFERENCES dbo.DimTerritories(Territory_SK),
    CONSTRAINT FK_DimTerritoriesHistory_SOR  FOREIGN KEY (SOR_SK)       REFERENCES dbo.Dim_SOR(SOR_SK)
);
GO

-- ============================================================
-- FactOrders  –  INSERT-based (append only, no snapshot date)
-- ============================================================
IF OBJECT_ID('dbo.FactOrders_Error', 'U') IS NOT NULL DROP TABLE dbo.FactOrders_Error;
IF OBJECT_ID('dbo.FactOrders', 'U') IS NOT NULL DROP TABLE dbo.FactOrders;
GO

CREATE TABLE dbo.FactOrders (
    FactOrder_SK        INT IDENTITY(1,1) PRIMARY KEY,
    -- foreign keys to dimensions
    Customer_SK         INT             NULL,
    Employee_SK         INT             NULL,
    Shipper_SK          INT             NULL,
    Territory_SK        INT             NULL,
    Product_SK          INT             NULL,
    Category_SK         INT             NULL,
    Supplier_SK         INT             NULL,
    -- natural keys (for reference / dedup)
    OrderID_NK          INT             NOT NULL,
    ProductID_NK        INT             NOT NULL,
    -- measures
    UnitPrice           DECIMAL(10,2)   NULL,
    Quantity            SMALLINT        NULL,
    Discount            FLOAT           NULL,
    Freight             DECIMAL(10,2)   NULL,
    LineTotal           AS (CAST(UnitPrice * Quantity * (1 - Discount) AS DECIMAL(12,2))),
    -- dates
    OrderDate           DATE            NULL,
    RequiredDate        DATE            NULL,
    ShippedDate         DATE            NULL,
    -- shipping details
    ShipName            NVARCHAR(100)   NULL,
    ShipAddress         NVARCHAR(200)   NULL,
    ShipCity            NVARCHAR(50)    NULL,
    ShipRegion          NVARCHAR(50)    NULL,
    ShipPostalCode      NVARCHAR(20)    NULL,
    ShipCountry         NVARCHAR(50)    NULL,
    -- SOR traceability (Orders staging)
    SOR_SK              INT             NOT NULL,
    staging_raw_id_sk   INT             NOT NULL,
    -- audit
    InsertedDate        DATETIME        NOT NULL DEFAULT GETDATE(),
    CONSTRAINT FK_FactOrders_Customer   FOREIGN KEY (Customer_SK)   REFERENCES dbo.DimCustomers(Customer_SK),
    CONSTRAINT FK_FactOrders_Employee   FOREIGN KEY (Employee_SK)   REFERENCES dbo.DimEmployees(Employee_SK),
    CONSTRAINT FK_FactOrders_Shipper    FOREIGN KEY (Shipper_SK)    REFERENCES dbo.DimShippers(Shipper_SK),
    CONSTRAINT FK_FactOrders_Territory  FOREIGN KEY (Territory_SK)  REFERENCES dbo.DimTerritories(Territory_SK),
    CONSTRAINT FK_FactOrders_Product    FOREIGN KEY (Product_SK)    REFERENCES dbo.DimProducts(Product_SK),
    CONSTRAINT FK_FactOrders_Category   FOREIGN KEY (Category_SK)   REFERENCES dbo.DimCategories(Category_SK),
    CONSTRAINT FK_FactOrders_Supplier   FOREIGN KEY (Supplier_SK)   REFERENCES dbo.DimSuppliers(Supplier_SK),
    CONSTRAINT FK_FactOrders_SOR        FOREIGN KEY (SOR_SK)        REFERENCES dbo.Dim_SOR(SOR_SK)
);
GO

-- ============================================================
-- FactOrders_Error  –  rows that failed dimension lookup
-- ============================================================
CREATE TABLE dbo.FactOrders_Error (
    FactOrderError_SK   INT IDENTITY(1,1) PRIMARY KEY,
    OrderID_NK          INT             NULL,
    ProductID_NK        INT             NULL,
    CustomerID_NK       NCHAR(5)        NULL,
    EmployeeID_NK       INT             NULL,
    ShipVia_NK          INT             NULL,
    TerritoryID_NK      NVARCHAR(20)    NULL,
    OrderDate           DATE            NULL,
    -- raw measures
    UnitPrice           DECIMAL(10,2)   NULL,
    Quantity            SMALLINT        NULL,
    Discount            FLOAT           NULL,
    Freight             DECIMAL(10,2)   NULL,
    -- error metadata
    ErrorReason         NVARCHAR(500)   NULL,
    SOR_SK              INT             NOT NULL,
    staging_raw_id_sk   INT             NOT NULL,
    InsertedDate        DATETIME        NOT NULL DEFAULT GETDATE(),
    CONSTRAINT FK_FactOrdersError_SOR FOREIGN KEY (SOR_SK) REFERENCES dbo.Dim_SOR(SOR_SK)
);
GO

PRINT 'All dimension and fact tables created successfully.';
GO
