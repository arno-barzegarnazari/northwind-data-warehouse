-- ============================================================
-- update_dim_territories.sql
-- SCD Type 4 (current table + history table)
-- Parameters:
--   {db_name},
--   {schema_name},
--   {dim_table},
--   {dim_history_table},
--   {staging_table}
-- ============================================================

USE [{db_name}];
GO

-- ─────────────────────────────────────────────────────────────
-- STEP 1 — INSERT BRAND-NEW TERRITORIES
-- ─────────────────────────────────────────────────────────────
INSERT INTO [{db_name}].[{schema_name}].[{dim_table}]
(
    TerritoryID_NK,
    TerritoryDescription,
    RegionID,
    SOR_SK,
    staging_raw_id_nk,
    InsertedDate
)
SELECT
    stg.TerritoryID,
    stg.TerritoryDescription,
    stg.RegionID,
    sor.SOR_SK,
    stg.staging_raw_id_sk,
    GETDATE()
FROM [{db_name}].[{schema_name}].[{staging_table}] AS stg
JOIN [{db_name}].[{schema_name}].[Dim_SOR] AS sor
    ON sor.StagingTableName = '{staging_table}'
WHERE NOT EXISTS (
    SELECT 1
    FROM [{db_name}].[{schema_name}].[{dim_table}] AS dim
    WHERE dim.TerritoryID_NK = stg.TerritoryID
);
GO


-- ─────────────────────────────────────────────────────────────
-- STEP 2 — ARCHIVE CHANGED ROWS INTO HISTORY TABLE
-- ─────────────────────────────────────────────────────────────
INSERT INTO [{db_name}].[{schema_name}].[{dim_history_table}]
(
    Territory_SK,
    TerritoryID_NK,
    TerritoryDescription,
    RegionID,
    SOR_SK,
    staging_raw_id_nk,
    ArchivedDate
)
SELECT
    dim.Territory_SK,
    dim.TerritoryID_NK,
    dim.TerritoryDescription,
    dim.RegionID,
    dim.SOR_SK,
    dim.staging_raw_id_nk,
    GETDATE()
FROM [{db_name}].[{schema_name}].[{dim_table}] AS dim
JOIN [{db_name}].[{schema_name}].[{staging_table}] AS stg
    ON stg.TerritoryID = dim.TerritoryID_NK
WHERE
       ISNULL(stg.TerritoryDescription, '') <> ISNULL(dim.TerritoryDescription, '')
    OR ISNULL(stg.RegionID, -1) <> ISNULL(dim.RegionID, -1);
GO


-- ─────────────────────────────────────────────────────────────
-- STEP 3 — OVERWRITE CURRENT ROW (SCD4 current table)
-- ─────────────────────────────────────────────────────────────
UPDATE dim
SET
    dim.TerritoryDescription = stg.TerritoryDescription,
    dim.RegionID             = stg.RegionID,
    dim.SOR_SK               = sor.SOR_SK,
    dim.staging_raw_id_nk    = stg.staging_raw_id_sk,
    dim.UpdatedDate          = GETDATE()
FROM [{db_name}].[{schema_name}].[{dim_table}] AS dim
JOIN [{db_name}].[{schema_name}].[{staging_table}] AS stg
    ON stg.TerritoryID = dim.TerritoryID_NK
JOIN [{db_name}].[{schema_name}].[Dim_SOR] AS sor
    ON sor.StagingTableName = '{staging_table}'
WHERE
       ISNULL(stg.TerritoryDescription, '') <> ISNULL(dim.TerritoryDescription, '')
    OR ISNULL(stg.RegionID, -1) <> ISNULL(dim.RegionID, -1);
GO
