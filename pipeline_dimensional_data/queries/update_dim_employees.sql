-- ============================================================
-- update_dim_employees.sql
-- Parameters: {db_name}, {schema_name}, {dim_table}, {staging_table}
-- TODO: Implement SCD logic for employees per project spec
-- ============================================================

USE {db_name};
GO
 
-- Step 1: Insert brand-new employees
INSERT INTO {schema_name}.{dim_table}
(
    EmployeeID_NK,
    LastName,
    FirstName,
    Title,
    TitleOfCourtesy,
    BirthDate,
    HireDate,
    Address,
    City,
    Region,
    PostalCode,
    Country,
    HomePhone,
    Extension,
    Notes,
    ReportsTo,
    PhotoPath,
    SOR_SK,
    staging_raw_id_nk,
    IsDeleted,
    InsertedDate
)
SELECT
    s.EmployeeID,
    s.LastName,
    s.FirstName,
    s.Title,
    s.TitleOfCourtesy,
    s.BirthDate,
    s.HireDate,
    s.Address,
    s.City,
    s.Region,
    s.PostalCode,
    s.Country,
    s.HomePhone,
    s.Extension,
    s.Notes,
    s.ReportsTo,
    s.PhotoPath,
    sor.SOR_SK,
    s.staging_raw_id_sk,
    0,          -- IsDeleted = false for a fresh insert
    GETDATE()
FROM  {schema_name}.{staging_table}  s
INNER JOIN {schema_name}.Dim_SOR     sor
       ON  sor.StagingTableName = '{staging_table}'
WHERE NOT EXISTS
(
    SELECT 1
    FROM   {schema_name}.{dim_table} d
    WHERE  d.EmployeeID_NK = s.EmployeeID
);
GO
 
-- Step 2: Overwrite changed attributes 
UPDATE d
SET
    d.LastName          = s.LastName,
    d.FirstName         = s.FirstName,
    d.Title             = s.Title,
    d.TitleOfCourtesy   = s.TitleOfCourtesy,
    d.BirthDate         = s.BirthDate,
    d.HireDate          = s.HireDate,
    d.Address           = s.Address,
    d.City              = s.City,
    d.Region            = s.Region,
    d.PostalCode        = s.PostalCode,
    d.Country           = s.Country,
    d.HomePhone         = s.HomePhone,
    d.Extension         = s.Extension,
    d.Notes             = s.Notes,
    d.ReportsTo         = s.ReportsTo,
    d.PhotoPath         = s.PhotoPath,
    d.UpdatedDate       = GETDATE()
FROM  {schema_name}.{dim_table}          d
INNER JOIN {schema_name}.{staging_table} s
       ON  d.EmployeeID_NK = s.EmployeeID
WHERE d.IsDeleted = 0
  AND
(
       ISNULL(d.LastName,        '') <> ISNULL(s.LastName,        '')
    OR ISNULL(d.FirstName,       '') <> ISNULL(s.FirstName,       '')
    OR ISNULL(d.Title,           '') <> ISNULL(s.Title,           '')
    OR ISNULL(d.TitleOfCourtesy, '') <> ISNULL(s.TitleOfCourtesy, '')
    OR ISNULL(CAST(d.BirthDate AS NVARCHAR), '') <> ISNULL(CAST(s.BirthDate AS NVARCHAR), '')
    OR ISNULL(CAST(d.HireDate  AS NVARCHAR), '') <> ISNULL(CAST(s.HireDate  AS NVARCHAR), '')
    OR ISNULL(d.Address,         '') <> ISNULL(s.Address,         '')
    OR ISNULL(d.City,            '') <> ISNULL(s.City,            '')
    OR ISNULL(d.Region,          '') <> ISNULL(s.Region,          '')
    OR ISNULL(d.PostalCode,      '') <> ISNULL(s.PostalCode,      '')
    OR ISNULL(d.Country,         '') <> ISNULL(s.Country,         '')
    OR ISNULL(d.HomePhone,       '') <> ISNULL(s.HomePhone,       '')
    OR ISNULL(d.Extension,       '') <> ISNULL(s.Extension,       '')
    OR ISNULL(d.ReportsTo,       -1) <> ISNULL(s.ReportsTo,       -1)
    OR ISNULL(d.PhotoPath,       '') <> ISNULL(s.PhotoPath,       '')
);
GO
 
-- Step 3: Logical Delete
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
    WHERE  s.EmployeeID = d.EmployeeID_NK
);
GO
 
-- -------------------------------------------------------
-- Step 4: Un-delete (employee reappears in source)
--   Restore the flag and refresh attributes.
-- -------------------------------------------------------
UPDATE d
SET
    d.IsDeleted   = 0,
    d.DeletedDate = NULL,
    d.UpdatedDate = GETDATE(),
    d.LastName          = s.LastName,
    d.FirstName         = s.FirstName,
    d.Title             = s.Title,
    d.TitleOfCourtesy   = s.TitleOfCourtesy,
    d.BirthDate         = s.BirthDate,
    d.HireDate          = s.HireDate,
    d.Address           = s.Address,
    d.City              = s.City,
    d.Region            = s.Region,
    d.PostalCode        = s.PostalCode,
    d.Country           = s.Country,
    d.HomePhone         = s.HomePhone,
    d.Extension         = s.Extension,
    d.Notes             = s.Notes,
    d.ReportsTo         = s.ReportsTo,
    d.PhotoPath         = s.PhotoPath
FROM  {schema_name}.{dim_table}          d
INNER JOIN {schema_name}.{staging_table} s
       ON  s.EmployeeID = d.EmployeeID_NK
WHERE d.IsDeleted = 1;
GO
