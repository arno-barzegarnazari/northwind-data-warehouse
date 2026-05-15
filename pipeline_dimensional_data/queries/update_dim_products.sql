-- ============================================================
-- update_dim_products.sql
-- Parameters: {db_name}, {schema_name}, {dim_table}, {staging_table}
-- TODO: Implement SCD logic for products per project spec
-- ============================================================

USE [{db_name}];
GO
 
-- ─────────────────────────────────────────────────────────────────────────────
-- STEP 1 — CLOSE ROWS WHOSE ATTRIBUTES HAVE CHANGED (standard SCD2)
-- ─────────────────────────────────────────────────────────────────────────────
-- We compare currently-active dimension rows (IsCurrent = 1) against staging.
-- If any tracked attribute differs, we close the old row.
--
-- Tracked attributes (a change in any of these = new version of the row):
--   ProductName, SupplierID, CategoryID, QuantityPerUnit, UnitPrice,
--   UnitsInStock, UnitsOnOrder, ReorderLevel, Discontinued
-- ─────────────────────────────────────────────────────────────────────────────
UPDATE dim
SET
    dim.IsCurrent = 0,
    dim.IsDeleted = 1,
    dim.EffectiveEndDate = CAST(GETDATE() AS DATE)
FROM [{db_name}].[{schema_name}].[{dim_table}] AS dim
WHERE dim.IsCurrent = 1
  AND EXISTS (
        SELECT 1
        FROM [{db_name}].[{schema_name}].[{staging_table}] AS stg
        WHERE stg.ProductID = dim.ProductID_NK
          AND (
              ISNULL(stg.ProductName,      '')    <> ISNULL(dim.ProductName,      '')
           OR ISNULL(stg.SupplierID,       -1)    <> ISNULL(dim.SupplierID,    -1)
           OR ISNULL(stg.CategoryID,       -1)    <> ISNULL(dim.CategoryID,    -1)
           OR ISNULL(stg.QuantityPerUnit,  '')    <> ISNULL(dim.QuantityPerUnit,  '')
           OR ISNULL(stg.UnitPrice,        -1)    <> ISNULL(dim.UnitPrice,        -1)
           OR ISNULL(stg.UnitsInStock,     -1)    <> ISNULL(dim.UnitsInStock,     -1)
           OR ISNULL(stg.UnitsOnOrder,     -1)    <> ISNULL(dim.UnitsOnOrder,     -1)
           OR ISNULL(stg.ReorderLevel,     -1)    <> ISNULL(dim.ReorderLevel,     -1)
           OR ISNULL(CAST(stg.Discontinued AS TINYINT), 0)
              <> ISNULL(dim.Discontinued, 0)
          )
      );
 
-- ─────────────────────────────────────────────────────────────────────────────
-- STEP 2 — CLOSE ROWS OF PRODUCTS THAT NO LONGER EXIST IN STAGING (delete closing)
-- ─────────────────────────────────────────────────────────────────────────────
-- If a product was active in the dim (IsCurrent = 1) but there is no matching
-- row in staging anymore, it has been removed from the source system.
-- We "soft-delete" it by closing the row: IsCurrent = 0, EffectiveEndDate = today.
-- We do NOT physically delete the row — history must be preserved.
-- ─────────────────────────────────────────────────────────────────────────────
UPDATE dim
SET
    dim.IsCurrent = 0,
    dim.EffectiveEndDate   = CAST(GETDATE() AS DATE)
FROM [{db_name}].[{schema_name}].[{dim_table}] AS dim
WHERE dim.IsCurrent = 1
  AND NOT EXISTS (
        SELECT 1
        FROM [{db_name}].[{schema_name}].[{staging_table}] AS stg
        WHERE stg.ProductID = dim.ProductID_NK
      );
 
-- ─────────────────────────────────────────────────────────────────────────────
-- STEP 3 — INSERT NEW ROWS (new products + versions of changed products)
-- ─────────────────────────────────────────────────────────────────────────────
-- After Steps 1 & 2, any product that changed or is truly new will have no
-- IsCurrent = 1 row.  We insert fresh rows for all staging products that
-- currently lack an active dimension row.
-- ─────────────────────────────────────────────────────────────────────────────
INSERT INTO [{db_name}].[{schema_name}].[{dim_table}] (
    ProductID_NK,
    SOR_SK,
    staging_raw_id_nk,
    ProductName,
    SupplierID,
    CategoryID,
    QuantityPerUnit,
    UnitPrice,
    UnitsInStock,
    UnitsOnOrder,
    ReorderLevel,
    Discontinued,
    EffectiveStartDate,
    EffectiveEndDate,
    IsCurrent,
    IsDeleted
)
SELECT
    stg.ProductID                     AS ProductID_NK,
    sor.SOR_SK                        AS SOR_SK,
    stg.staging_raw_id_sk             AS staging_raw_id_nk,
    stg.ProductName,
    stg.SupplierID                    AS SupplierID,
    stg.CategoryID                    AS CategoryID,
    stg.QuantityPerUnit,
    stg.UnitPrice,
    stg.UnitsInStock,
    stg.UnitsOnOrder,
    stg.ReorderLevel,
    stg.Discontinued,
    CAST(GETDATE() AS DATE)           AS EffectiveStartDate,
    NULL                              AS EffectiveEndDate,
    1                                 AS IsCurrent,
    0                                 AS IsDeleted
FROM [{db_name}].[{schema_name}].[{staging_table}] AS stg
JOIN [{db_name}].[{schema_name}].[Dim_SOR] AS sor
    ON sor.StagingTableName = '{staging_table}'
-- Insert only when no active row exists (covers new AND just-changed products)
WHERE NOT EXISTS (
    SELECT 1
    FROM [{db_name}].[{schema_name}].[{dim_table}] AS dim
    WHERE dim.ProductID_NK = stg.ProductID
      AND dim.IsCurrent = 1
);
GO
