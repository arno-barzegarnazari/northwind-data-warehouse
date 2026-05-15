-- ============================================================
-- update_dim_customers.sql
-- Parameters: {db_name}, {schema_name}, {dim_table}, {staging_table}
-- TODO: Implement SCD logic for customers per project spec
-- ============================================================

USE [{db_name}];
GO
 
-- ─────────────────────────────────────────────────────────────────────────────
-- STEP 1 — CLOSE ROWS THAT HAVE CHANGED
-- ─────────────────────────────────────────────────────────────────────────────
-- We join the current dimension rows (IsCurrent = 1) against the staging table
-- on the natural key (CustomerID).  If ANY tracked attribute has changed, we
-- mark that dimension row as historical by setting IsCurrent = 0 and
-- recording ValidTo = today.
--
-- Tracked attributes for SCD2 (change triggers a new row):
--   CompanyName, ContactName, ContactTitle, Address, City, Region,
--   PostalCode, Country, Phone, Fax
-- ─────────────────────────────────────────────────────────────────────────────
UPDATE dim
SET
    dim.IsCurrent = 0,
    dim.ValidTo   = CAST(GETDATE() AS DATE)
FROM [{db_name}].[{schema_name}].[{dim_table}] AS dim
-- Only look at currently-active rows
WHERE dim.IsCurrent = 1
  AND EXISTS (
        SELECT 1
        FROM [{db_name}].[{schema_name}].[{stg_table}] AS stg
        WHERE stg.CustomerID = dim.CustomerID_nk   -- match on natural key
          AND (
              -- Compare every tracked attribute; NULL-safe using ISNULL
              ISNULL(stg.CompanyName,  '')  <> ISNULL(dim.CompanyName,  '')
           OR ISNULL(stg.ContactName,  '')  <> ISNULL(dim.ContactName,  '')
           OR ISNULL(stg.ContactTitle, '')  <> ISNULL(dim.ContactTitle, '')
           OR ISNULL(stg.Address,      '')  <> ISNULL(dim.Address,      '')
           OR ISNULL(stg.City,         '')  <> ISNULL(dim.City,         '')
           OR ISNULL(stg.Region,       '')  <> ISNULL(dim.Region,       '')
           OR ISNULL(stg.PostalCode,   '')  <> ISNULL(dim.PostalCode,   '')
           OR ISNULL(stg.Country,      '')  <> ISNULL(dim.Country,      '')
           OR ISNULL(stg.Phone,        '')  <> ISNULL(dim.Phone,        '')
           OR ISNULL(stg.Fax,          '')  <> ISNULL(dim.Fax,          '')
          )
      );
 
-- ─────────────────────────────────────────────────────────────────────────────
-- STEP 2 — INSERT NEW / CHANGED ROWS
-- ─────────────────────────────────────────────────────────────────────────────
-- We insert a new dimension row for:
--   (a) Brand-new customers (CustomerID not yet in the dim table at all)
--   (b) Customers whose old row was just closed in Step 1
--       (IsCurrent = 0 now, so no active row exists for them anymore)
--
-- ValidFrom = today, ValidTo = NULL, IsCurrent = 1
-- SOR_SK is looked up from Dim_SOR so every row knows which source table
-- it came from, as required by the project specification.
-- ─────────────────────────────────────────────────────────────────────────────
INSERT INTO [{db_name}].[{schema_name}].[{dim_table}] (
    -- Natural key & SOR traceability
    CustomerID_nk,
    SOR_SK,
    StagingRawID_nk,
    -- Business attributes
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
    -- SCD2 validity columns
    ValidFrom,
    ValidTo,
    IsCurrent
)
SELECT
    stg.CustomerID                    AS CustomerID_nk,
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
    CAST(GETDATE() AS DATE)           AS ValidFrom,
    NULL                              AS ValidTo,      -- NULL = still active
    1                                 AS IsCurrent
FROM [{db_name}].[{schema_name}].[{stg_table}] AS stg
-- Pull the surrogate key for this source table from Dim_SOR
JOIN [{db_name}].[{schema_name}].[{sor_table}] AS sor
    ON sor.StagingTableName = '{stg_table}'
-- Only insert if there is NO currently-active row for this customer.
-- This handles both: (a) truly new customers, and (b) customers whose
-- row was closed in Step 1 — they no longer have IsCurrent = 1.
WHERE NOT EXISTS (
    SELECT 1
    FROM [{db_name}].[{schema_name}].[{dim_table}] AS dim
    WHERE dim.CustomerID_nk = stg.CustomerID
      AND dim.IsCurrent = 1
);
GO
