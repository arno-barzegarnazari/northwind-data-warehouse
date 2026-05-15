-- ============================================================
-- update_dim_categories.sql
-- SCD Type 1 (pure overwrite – no logical delete for Group 2/4)
-- Parameters: {db_name}, {schema_name}, {dim_table}, {staging_table}
-- ============================================================

USE {db_name};
GO
 
-- Step 1: Insert brand-new categories
INSERT INTO {schema_name}.{dim_table}
(
    CategoryID_NK,
    CategoryName,
    Description,
    SOR_SK,
    staging_raw_id_nk,
    InsertedDate
)
SELECT
    s.CategoryID,
    s.CategoryName,
    s.Description,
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
    WHERE  d.CategoryID_NK = s.CategoryID
);
GO
 
-- Step 2: Overwrite changed attributes (SCD1 — no history)
UPDATE d
SET
    d.CategoryName  = s.CategoryName,
    d.Description   = s.Description,
    d.UpdatedDate   = GETDATE()
FROM  {schema_name}.{dim_table}      d
INNER JOIN {schema_name}.{staging_table} s
       ON  d.CategoryID_NK = s.CategoryID
WHERE
    d.CategoryName           <> s.CategoryName
    OR ISNULL(d.Description, '') <> ISNULL(s.Description, '');
GO
