-- ============================================================
-- update_dim_region.sql
-- Parameters: {db_name}, {schema_name}, {dim_table}, {staging_table}
-- TODO: Implement SCD logic for region per project spec
-- ============================================================

USE {db_name};
GO
 
-- Step 1: Insert brand-new regions into the main table
INSERT INTO {schema_name}.{dim_table}
(
    RegionID_NK,
    RegionDescription,
    SOR_SK,
    staging_raw_id_nk,
    InsertedDate
)
SELECT
    s.RegionID,
    s.RegionDescription,
    sor.SOR_SK,
    s.staging_raw_id_sk,
    GETDATE()
FROM  {schema_name}.{staging_table}  s
INNER JOIN {schema_name}.Dim_SOR     sor
       ON  sor.StagingTableName = '{staging_table}'
WHERE NOT EXISTS
(
    SELECT 1
    FROM   {schema_name}.{dim_table} d
    WHERE  d.RegionID_NK = s.RegionID
);
GO
 
-- Step 2a: Archive the current (about-to-be-changed) main rows
--          into DimRegion_History BEFORE overwriting.
INSERT INTO {schema_name}.{dim_table}_History
(
    Region_SK,
    RegionID_NK,
    RegionDescription,
    SOR_SK,
    staging_raw_id_nk,
    ArchivedDate
)
SELECT
    d.Region_SK,
    d.RegionID_NK,
    d.RegionDescription,
    d.SOR_SK,
    d.staging_raw_id_nk,
    GETDATE()
FROM  {schema_name}.{dim_table}          d
INNER JOIN {schema_name}.{staging_table} s
       ON  d.RegionID_NK = s.RegionID
WHERE
    ISNULL(d.RegionDescription, '') <> ISNULL(s.RegionDescription, '');
GO
 
-- Step 2b: Overwrite the main table with the new values
UPDATE d
SET
    d.RegionDescription = s.RegionDescription,
    d.UpdatedDate       = GETDATE()
FROM  {schema_name}.{dim_table}          d
INNER JOIN {schema_name}.{staging_table} s
       ON  d.RegionID_NK = s.RegionID
WHERE
    ISNULL(d.RegionDescription, '') <> ISNULL(s.RegionDescription, '');
GO
