-- ============================================================
-- update_dim_suppliers.sql
-- SCD Type 3
-- Tracks one historical attribute:
--   ContactName_Current -> ContactName_Prior
-- ============================================================

USE {db_name};
GO


-- ─────────────────────────────────────────────────────────────
-- STEP 1 — UPDATE CHANGED SUPPLIERS
-- ─────────────────────────────────────────────────────────────
UPDATE dim
SET
    dim.CompanyName = stg.CompanyName,

    -- SCD3 logic:
    -- move old current value into prior column
    dim.ContactName_Prior =
        CASE
            WHEN ISNULL(stg.ContactName, '') <> ISNULL(dim.ContactName_Current, '')
            THEN dim.ContactName_Current
            ELSE dim.ContactName_Prior
        END,

    -- always store newest value as current
    dim.ContactName_Current = stg.ContactName,

    dim.ContactTitle = stg.ContactTitle,
    dim.Address      = stg.Address,
    dim.City         = stg.City,
    dim.Region       = stg.Region,
    dim.PostalCode   = stg.PostalCode,
    dim.Country      = stg.Country,
    dim.Phone        = stg.Phone,
    dim.Fax          = stg.Fax,
    dim.HomePage     = stg.HomePage,

    dim.SOR_SK             = sor.SOR_SK,
    dim.staging_raw_id_nk  = stg.staging_raw_id_sk,
    dim.UpdatedDate        = GETDATE()

FROM {schema_name}.{dim_table} dim
JOIN {schema_name}.{staging_table} stg
    ON stg.SupplierID = dim.SupplierID_NK
JOIN {schema_name}.Dim_SOR sor
    ON sor.StagingTableName = '{staging_table}'

WHERE
       ISNULL(stg.CompanyName, '') <> ISNULL(dim.CompanyName, '')
    OR ISNULL(stg.ContactName, '') <> ISNULL(dim.ContactName_Current, '')
    OR ISNULL(stg.ContactTitle, '') <> ISNULL(dim.ContactTitle, '')
    OR ISNULL(stg.Address, '') <> ISNULL(dim.Address, '')
    OR ISNULL(stg.City, '') <> ISNULL(dim.City, '')
    OR ISNULL(stg.Region, '') <> ISNULL(dim.Region, '')
    OR ISNULL(stg.PostalCode, '') <> ISNULL(dim.PostalCode, '')
    OR ISNULL(stg.Country, '') <> ISNULL(dim.Country, '')
    OR ISNULL(stg.Phone, '') <> ISNULL(dim.Phone, '')
    OR ISNULL(stg.Fax, '') <> ISNULL(dim.Fax, '')
    OR ISNULL(stg.HomePage, '') <> ISNULL(dim.HomePage, '');
GO


-- ─────────────────────────────────────────────────────────────
-- STEP 2 — INSERT BRAND-NEW SUPPLIERS
-- ─────────────────────────────────────────────────────────────
INSERT INTO {schema_name}.{dim_table}
(
    SupplierID_NK,
    CompanyName,
    ContactName_Current,
    ContactName_Prior,
    ContactTitle,
    Address,
    City,
    Region,
    PostalCode,
    Country,
    Phone,
    Fax,
    HomePage,
    SOR_SK,
    staging_raw_id_nk,
    InsertedDate
)
SELECT
    stg.SupplierID,
    stg.CompanyName,
    stg.ContactName,
    NULL AS ContactName_Prior,
    stg.ContactTitle,
    stg.Address,
    stg.City,
    stg.Region,
    stg.PostalCode,
    stg.Country,
    stg.Phone,
    stg.Fax,
    stg.HomePage,
    sor.SOR_SK,
    stg.staging_raw_id_sk,
    GETDATE()

FROM {schema_name}.{staging_table} stg
JOIN {schema_name}.Dim_SOR sor
    ON sor.StagingTableName = '{staging_table}'

WHERE NOT EXISTS (
    SELECT 1
    FROM {schema_name}.{dim_table} dim
    WHERE dim.SupplierID_NK = stg.SupplierID
);
GO
