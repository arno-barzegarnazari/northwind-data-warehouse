-- ============================================================
-- update_dim_suppliers.sql
-- Parameters: {db_name}, {schema_name}, {dim_table}, {staging_table}
-- TODO: Implement SCD logic for suppliers per project spec
-- ============================================================

USE [{db_name}];
GO
 
-- ─────────────────────────────────────────────────────────────────────────────
-- STEP 1 — ARCHIVE CHANGED ROWS INTO THE HISTORY TABLE
-- ─────────────────────────────────────────────────────────────────────────────
-- Before we overwrite anything in DimSuppliers, we copy the current (soon-to-be
-- old) row into DimSuppliers_History, stamping it with today as ChangeDate.
-- We only archive rows that have actually changed — no-op rows are skipped.
-- ─────────────────────────────────────────────────────────────────────────────
INSERT INTO [{db_name}].[{schema_name}].[{dim_table}_History] (
    Supplier_SK,            -- FK back to the current table's surrogate key
    SupplierID_nk,
    SOR_SK,
    StagingRawID_nk,
    CompanyName,
    ContactName,
    ContactTitle,
    Address,
    City,
    Region,
    PostalCode,
    Country,
    Phone,
    Fax,
    HomePage,
    ChangeDate              -- when this version was superseded
)
SELECT
    dim.Supplier_SK,
    dim.SupplierID_nk,
    dim.SOR_SK,
    dim.StagingRawID_nk,
    dim.CompanyName,
    dim.ContactName,
    dim.ContactTitle,
    dim.Address,
    dim.City,
    dim.Region,
    dim.PostalCode,
    dim.Country,
    dim.Phone,
    dim.Fax,
    dim.HomePage,
    CAST(GETDATE() AS DATE) AS ChangeDate
FROM [{db_name}].[{schema_name}].[{dim_table}] AS dim
-- Join to staging to find rows that actually changed
JOIN [{db_name}].[{schema_name}].[{stg_table}] AS stg
    ON stg.SupplierID = dim.SupplierID_nk
WHERE
    -- Archive only when at least one attribute has changed
    ISNULL(stg.CompanyName,  '') <> ISNULL(dim.CompanyName,  '')
 OR ISNULL(stg.ContactName,  '') <> ISNULL(dim.ContactName,  '')
 OR ISNULL(stg.ContactTitle, '') <> ISNULL(dim.ContactTitle, '')
 OR ISNULL(stg.Address,      '') <> ISNULL(dim.Address,      '')
 OR ISNULL(stg.City,         '') <> ISNULL(dim.City,         '')
 OR ISNULL(stg.Region,       '') <> ISNULL(dim.Region,       '')
 OR ISNULL(stg.PostalCode,   '') <> ISNULL(dim.PostalCode,   '')
 OR ISNULL(stg.Country,      '') <> ISNULL(dim.Country,      '')
 OR ISNULL(stg.Phone,        '') <> ISNULL(dim.Phone,        '')
 OR ISNULL(stg.Fax,          '') <> ISNULL(dim.Fax,          '')
 OR ISNULL(stg.HomePage,     '') <> ISNULL(dim.HomePage,     '');
 
-- ─────────────────────────────────────────────────────────────────────────────
-- STEP 2 — UPDATE CHANGED ROWS IN THE CURRENT TABLE (DimSuppliers)
-- ─────────────────────────────────────────────────────────────────────────────
-- Now that the old version is safely archived, overwrite the current row with
-- the new values.  DimSuppliers always reflects the latest state.
-- ─────────────────────────────────────────────────────────────────────────────
UPDATE dim
SET
    dim.CompanyName     = stg.CompanyName,
    dim.ContactName     = stg.ContactName,
    dim.ContactTitle    = stg.ContactTitle,
    dim.Address         = stg.Address,
    dim.City            = stg.City,
    dim.Region          = stg.Region,
    dim.PostalCode      = stg.PostalCode,
    dim.Country         = stg.Country,
    dim.Phone           = stg.Phone,
    dim.Fax             = stg.Fax,
    dim.HomePage        = stg.HomePage,
    dim.SOR_SK          = sor.SOR_SK,
    dim.StagingRawID_nk = stg.staging_raw_id_sk
FROM [{db_name}].[{schema_name}].[{dim_table}] AS dim
JOIN [{db_name}].[{schema_name}].[{stg_table}] AS stg
    ON stg.SupplierID = dim.SupplierID_nk
JOIN [{db_name}].[{schema_name}].[{sor_table}] AS sor
    ON sor.StagingTableName = '{stg_table}'
-- Repeat the same change-detection predicate so we only touch changed rows
WHERE
    ISNULL(stg.CompanyName,  '') <> ISNULL(dim.CompanyName,  '')
 OR ISNULL(stg.ContactName,  '') <> ISNULL(dim.ContactName,  '')
 OR ISNULL(stg.ContactTitle, '') <> ISNULL(dim.ContactTitle, '')
 OR ISNULL(stg.Address,      '') <> ISNULL(dim.Address,      '')
 OR ISNULL(stg.City,         '') <> ISNULL(dim.City,         '')
 OR ISNULL(stg.Region,       '') <> ISNULL(dim.Region,       '')
 OR ISNULL(stg.PostalCode,   '') <> ISNULL(dim.PostalCode,   '')
 OR ISNULL(stg.Country,      '') <> ISNULL(dim.Country,      '')
 OR ISNULL(stg.Phone,        '') <> ISNULL(dim.Phone,        '')
 OR ISNULL(stg.Fax,          '') <> ISNULL(dim.Fax,          '')
 OR ISNULL(stg.HomePage,     '') <> ISNULL(dim.HomePage,     '');
 
-- ─────────────────────────────────────────────────────────────────────────────
-- STEP 3 — INSERT BRAND-NEW SUPPLIERS INTO THE CURRENT TABLE
-- ─────────────────────────────────────────────────────────────────────────────
-- New suppliers go straight into DimSuppliers only (no history yet — they have
-- never changed, so there is nothing to archive).
-- ─────────────────────────────────────────────────────────────────────────────
INSERT INTO [{db_name}].[{schema_name}].[{dim_table}] (
    SupplierID_nk,
    SOR_SK,
    StagingRawID_nk,
    CompanyName,
    ContactName,
    ContactTitle,
    Address,
    City,
    Region,
    PostalCode,
    Country,
    Phone,
    Fax,
    HomePage
)
SELECT
    stg.SupplierID                    AS SupplierID_nk,
    sor.SOR_SK                        AS SOR_SK,
    stg.staging_raw_id_sk             AS StagingRawID_nk,
    stg.CompanyName,
    stg.ContactName,
    stg.ContactTitle,
    stg.Address,
    stg.City,
    stg.Region,
    stg.PostalCode,
    stg.Country,
    stg.Phone,
    stg.Fax,
    stg.HomePage
FROM [{db_name}].[{schema_name}].[{stg_table}] AS stg
JOIN [{db_name}].[{schema_name}].[{sor_table}] AS sor
    ON sor.StagingTableName = '{stg_table}'
-- Only insert when this supplier does not exist at all in the current table
WHERE NOT EXISTS (
    SELECT 1
    FROM [{db_name}].[{schema_name}].[{dim_table}] AS dim
    WHERE dim.SupplierID_nk = stg.SupplierID
);
GO
