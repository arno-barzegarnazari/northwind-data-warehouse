-- ============================================================
-- DS206 Group Project 2
-- File: dimensional_db_creation.sql
-- Description: Creates the ORDER_DDS dimensional database
-- ============================================================

USE master;
GO

IF EXISTS (SELECT name FROM sys.databases WHERE name = N'ORDER_DDS')
BEGIN
    ALTER DATABASE ORDER_DDS SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE ORDER_DDS;
END
GO

CREATE DATABASE ORDER_DDS;
GO

PRINT 'Database ORDER_DDS created successfully.';
GO
