-- ============================================================
-- update_dim_territories.sql
-- Parameters: {db_name}, {schema_name}, {dim_table}, {staging_table}
-- TODO: Implement SCD logic for territories per project spec
-- ============================================================

USE [{db_name}];
GO
 
-- ─────────────────────────────────────────────────────────────────────────────
-- STEP 1 — UPDATE EXISTING TERRITORIES
-- ─────────────────────────────────────────────────────────────────────────────
-- We match on TerritoryID (natural key).
-- Sub-case A: TerritoryDescription changed
--   → Shift Current → Prior, write new value into Current, update LastChangeDate
--   → Also overwrite TerritoryCode and RegionID_nk (simple SCD1-style overwrites)
-- Sub-case B: TerritoryDescription did NOT change but other columns did
--   → Simple overwrite of TerritoryCode / RegionID_nk (no shift needed)
--
-- Both sub-cases are handled by a single UPDATE below.
-- We use CASE to decide whether to shift the description columns.
-- ─────────────────────────────────────────────────────────────────────────────
UPDATE dim
SET
    -- SCD3: shift description only when it actually changed
    dim.Prior_TerritoryDescription
        = CASE
              WHEN ISNULL(stg.TerritoryDescription, '') <> ISNULL(dim.Current_TerritoryDescription, '')
              THEN dim.Current_TerritoryDescription   -- shift old current → prior
              ELSE dim.Prior_TerritoryDescription     -- no change: keep prior as-is
          END,
 
    dim.Current_TerritoryDescription
        = stg.TerritoryDescription,                  -- always write latest value
 
    -- Record when the last tracked-attribute change happened
    dim.LastChangeDate
        = CASE
              WHEN ISNULL(stg.TerritoryDescription, '') <> ISNULL(dim.Current_TerritoryDescription, '')
              THEN CAST(GETDATE() AS DATE)
              ELSE dim.LastChangeDate                -- no description change: keep old date
          END,
 
    -- Non-tracked attributes: simple overwrite (SCD1-style within the SCD3 row)
    dim.TerritoryCode   = stg.TerritoryCode,
    dim.RegionID_nk     = stg.RegionID,
    -- Refresh SOR traceability
    dim.SOR_SK          = sor.SOR_SK,
    dim.StagingRawID_nk = stg.staging_raw_id_sk
 
FROM [{db_name}].[{schema_name}].[{dim_table}] AS dim
JOIN [{db_name}].[{schema_name}].[{stg_table}] AS stg
    ON stg.TerritoryID = dim.TerritoryID_nk       -- match on natural key
JOIN [{db_name}].[{schema_name}].[{sor_table}] AS sor
    ON sor.StagingTableName = '{stg_table}'
-- Only update when something actually differs (avoid unnecessary writes)
WHERE
    ISNULL(stg.TerritoryDescription, '') <> ISNULL(dim.Current_TerritoryDescription, '')
 OR ISNULL(stg.TerritoryCode,        '') <> ISNULL(dim.TerritoryCode,        '')
 OR ISNULL(stg.RegionID,             -1) <> ISNULL(dim.RegionID_nk,          -1);
 
-- ─────────────────────────────────────────────────────────────────────────────
-- STEP 2 — INSERT BRAND-NEW TERRITORIES
-- ─────────────────────────────────────────────────────────────────────────────
-- New territories have no prior history, so Prior_TerritoryDescription = NULL.
-- LastChangeDate = today (the day this record first appeared).
-- ─────────────────────────────────────────────────────────────────────────────
INSERT INTO [{db_name}].[{schema_name}].[{dim_table}] (
    TerritoryID_nk,
    SOR_SK,
    StagingRawID_nk,
    TerritoryCode,
    Current_TerritoryDescription,
    Prior_TerritoryDescription,      -- NULL for a brand-new record
    RegionID_nk,
    LastChangeDate
)
SELECT
    stg.TerritoryID                   AS TerritoryID_nk,
    sor.SOR_SK                        AS SOR_SK,
    stg.staging_raw_id_sk             AS StagingRawID_nk,
    stg.TerritoryCode,
    stg.TerritoryDescription          AS Current_TerritoryDescription,
    NULL                              AS Prior_TerritoryDescription,
    stg.RegionID                      AS RegionID_nk,
    CAST(GETDATE() AS DATE)           AS LastChangeDate
FROM [{db_name}].[{schema_name}].[{stg_table}] AS stg
JOIN [{db_name}].[{schema_name}].[{sor_table}] AS sor
    ON sor.StagingTableName = '{stg_table}'
-- Insert only when the territory does not exist at all in the dim yet
WHERE NOT EXISTS (
    SELECT 1
    FROM [{db_name}].[{schema_name}].[{dim_table}] AS dim
    WHERE dim.TerritoryID_nk = stg.TerritoryID
);
GO
