-- ============================================================
-- update_fact_error.sql
-- Parameters: {db_name}, {schema_name}, {fact_table},
--             {start_date}, {end_date}
-- ============================================================

USE {db_name};
GO

-- Insert rows where at least one required dimension lookup failed
INSERT INTO {schema_name}.{fact_table}
(
    OrderID_NK, ProductID_NK,
    CustomerID_NK, EmployeeID_NK, ShipVia_NK, TerritoryID_NK,
    OrderDate, UnitPrice, Quantity, Discount, Freight,
    ErrorReason, SOR_SK, staging_raw_id_sk
)
SELECT
    o.OrderID,
    od.ProductID,
    o.CustomerID,
    o.EmployeeID,
    o.ShipVia,
    o.TerritoryID,
    o.OrderDate,
    od.UnitPrice,
    od.Quantity,
    od.Discount,
    o.Freight,
    CONCAT(
        CASE WHEN c.Customer_SK  IS NULL THEN 'Missing Customer; '  ELSE '' END,
        CASE WHEN e.Employee_SK  IS NULL THEN 'Missing Employee; '  ELSE '' END,
        CASE WHEN sh.Shipper_SK  IS NULL THEN 'Missing Shipper; '   ELSE '' END,
        CASE WHEN p.Product_SK   IS NULL THEN 'Missing Product; '   ELSE '' END
    ),
    sor.SOR_SK,
    o.staging_raw_id_sk
FROM {schema_name}.staging_raw_Orders o
INNER JOIN {schema_name}.staging_raw_OrderDetails od ON od.OrderID = o.OrderID
INNER JOIN {schema_name}.Dim_SOR sor ON sor.StagingTableName = 'staging_raw_Orders'
LEFT JOIN  {schema_name}.DimCustomers  c  ON c.CustomerID_NK  = o.CustomerID AND c.IsCurrent = 1
LEFT JOIN  {schema_name}.DimEmployees  e  ON e.EmployeeID_NK  = o.EmployeeID AND e.IsDeleted = 0
LEFT JOIN  {schema_name}.DimShippers   sh ON sh.ShipperID_NK  = o.ShipVia    AND sh.IsDeleted = 0
LEFT JOIN  {schema_name}.DimProducts   p  ON p.ProductID_NK   = od.ProductID AND p.IsCurrent = 1 AND p.IsDeleted = 0
WHERE o.OrderDate BETWEEN '{start_date}' AND '{end_date}'
  AND (
      c.Customer_SK IS NULL OR
      e.Employee_SK IS NULL OR
      sh.Shipper_SK IS NULL OR
      p.Product_SK  IS NULL
  );
GO
