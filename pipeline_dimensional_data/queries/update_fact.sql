-- ============================================================
-- update_fact.sql  (INSERT-based fact – Group 2/4)
-- Parameters: {db_name}, {schema_name}, {fact_table},
--             {start_date}, {end_date}
--
-- INSERT strategy: append new order lines that don't already
-- exist in the fact table (idempotent via NOT EXISTS check).
-- Only rows where ALL required dimension lookups succeed are inserted.
-- ============================================================

USE {db_name};
GO

INSERT INTO {schema_name}.{fact_table}
(
    Customer_SK, Employee_SK, Shipper_SK, Territory_SK,
    Product_SK, Category_SK, Supplier_SK,
    OrderID_NK, ProductID_NK,
    UnitPrice, Quantity, Discount, Freight,
    OrderDate, RequiredDate, ShippedDate,
    ShipName, ShipAddress, ShipCity, ShipRegion, ShipPostalCode, ShipCountry,
    SOR_SK, staging_raw_id_sk, InsertedDate
)
SELECT
    c.Customer_SK,
    e.Employee_SK,
    sh.Shipper_SK,
    t.Territory_SK,
    p.Product_SK,
    cat.Category_SK,
    sup.Supplier_SK,
    o.OrderID,
    od.ProductID,
    od.UnitPrice,
    od.Quantity,
    od.Discount,
    o.Freight,
    o.OrderDate,
    o.RequiredDate,
    o.ShippedDate,
    o.ShipName, o.ShipAddress, o.ShipCity, o.ShipRegion, o.ShipPostalCode, o.ShipCountry,
    sor.SOR_SK,
    o.staging_raw_id_sk,
    GETDATE()
FROM {schema_name}.staging_raw_Orders o
INNER JOIN {schema_name}.staging_raw_OrderDetails od  ON od.OrderID      = o.OrderID
INNER JOIN {schema_name}.Dim_SOR sor                  ON sor.StagingTableName = 'staging_raw_Orders'
LEFT JOIN  {schema_name}.DimCustomers   c   ON c.CustomerID_NK  = o.CustomerID  AND c.IsCurrent = 1
LEFT JOIN  {schema_name}.DimEmployees   e   ON e.EmployeeID_NK  = o.EmployeeID  AND e.IsDeleted = 0
LEFT JOIN  {schema_name}.DimShippers    sh  ON sh.ShipperID_NK  = o.ShipVia     AND sh.IsDeleted = 0
LEFT JOIN  {schema_name}.DimTerritories t   ON t.TerritoryID_NK = o.TerritoryID
LEFT JOIN  {schema_name}.DimProducts    p   ON p.ProductID_NK   = od.ProductID  AND p.IsCurrent = 1 AND p.IsDeleted = 0
LEFT JOIN  {schema_name}.DimCategories  cat ON cat.CategoryID_NK = p.CategoryID
LEFT JOIN  {schema_name}.DimSuppliers   sup ON sup.SupplierID_NK = p.SupplierID
WHERE o.OrderDate BETWEEN '{start_date}' AND '{end_date}'
  AND c.Customer_SK  IS NOT NULL
  AND e.Employee_SK  IS NOT NULL
  AND sh.Shipper_SK  IS NOT NULL
  AND p.Product_SK   IS NOT NULL
  -- idempotency: skip rows already loaded
  AND NOT EXISTS (
      SELECT 1
      FROM {schema_name}.{fact_table} f
      WHERE f.OrderID_NK   = o.OrderID
        AND f.ProductID_NK = od.ProductID
  );
GO
