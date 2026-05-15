-- ============================================================
-- update_dim_shippers.sql
-- Parameters: {db_name}, {schema_name}, {dim_table}, {staging_table}
-- TODO: Implement SCD logic for shippers per project spec
-- ============================================================

USE {db_name};
GO
 
-- Step 1: Insert brand-new shippers
INSERT INTO {schema_name}.{dim_table}
(
    ShipperID_NK,
    CompanyName,
    Phone,
    SOR_SK,
    staging_raw_id_nk,
    IsDeleted,
    InsertedDate
)
SELECT
    s.ShipperID,
    s.CompanyName,
    s.Phone,
    sor.SOR_SK,
    s.staging_raw_id_sk,
    0,          -- IsDeleted = false for fresh insert
    GETDATE()
FROM  {schema_name}.{staging_table}  s
INNER JOIN {schema_name}.Dim_SOR     sor
       ON  sor.StagingTableName = '{staging_table}'
WHERE NOT EXISTS
(
    SELECT 1
    FROM   {schema_name}.{dim_table} d
    WHERE  d.ShipperID_NK = s.ShipperID
);
GO
 
-- Step 2: Overwrite changed attributes (SCD1 — no history)
UPDATE d
SET
    d.CompanyName = s.CompanyName,
    d.Phone       = s.Phone,
    d.UpdatedDate = GETDATE()
FROM  {schema_name}.{dim_table}          d
INNER JOIN {schema_name}.{staging_table} s
       ON  d.ShipperID_NK = s.ShipperID
WHERE d.IsDeleted = 0
  AND
(
       ISNULL(d.CompanyName, '') <> ISNULL(s.CompanyName, '')
    OR ISNULL(d.Phone,       '') <> ISNULL(s.Phone,       '')
);
GO
 
-- Step 3: Logical Delete
--   Shippers no longer present in staging get flagged.
UPDATE d
SET
    d.IsDeleted   = 1,
    d.DeletedDate = GETDATE()
FROM  {schema_name}.{dim_table} d
WHERE d.IsDeleted = 0
  AND NOT EXISTS
(
    SELECT 1
    FROM   {schema_name}.{staging_table} s
    WHERE  s.ShipperID = d.ShipperID_NK
);
GO
 
-- Step 4: Un-delete (shipper reappears in source)
UPDATE d
SET
    d.IsDeleted   = 0,
    d.DeletedDate = NULL,
    d.CompanyName = s.CompanyName,
    d.Phone       = s.Phone,
    d.UpdatedDate = GETDATE()
FROM  {schema_name}.{dim_table}          d
INNER JOIN {schema_name}.{staging_table} s
       ON  s.ShipperID = d.ShipperID_NK
WHERE d.IsDeleted = 1;
GO
