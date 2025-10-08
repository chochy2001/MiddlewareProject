-- SQL Server Database Initialization Script
-- Creates database, user, customers table, and sample data for ODBC service demo

USE master;
GO

-- Create database if it doesn't exist
IF NOT EXISTS (SELECT name FROM sys.databases WHERE name = 'CrudDB')
BEGIN
    CREATE DATABASE CrudDB;
    PRINT 'Database CrudDB created successfully';
END
ELSE
BEGIN
    PRINT 'Database CrudDB already exists';
END
GO

USE CrudDB;
GO

-- Create login and user for ODBC connection
IF NOT EXISTS (SELECT name FROM sys.server_principals WHERE name = 'crud_user')
BEGIN
    CREATE LOGIN crud_user WITH PASSWORD = 'CrudPass123!';
    PRINT 'Login crud_user created successfully';
END
ELSE
BEGIN
    PRINT 'Login crud_user already exists';
END
GO

IF NOT EXISTS (SELECT name FROM sys.database_principals WHERE name = 'crud_user')
BEGIN
    CREATE USER crud_user FOR LOGIN crud_user;
    PRINT 'User crud_user created successfully';
END
ELSE
BEGIN
    PRINT 'User crud_user already exists';
END
GO

-- Grant permissions to crud_user
ALTER ROLE db_datareader ADD MEMBER crud_user;
ALTER ROLE db_datawriter ADD MEMBER crud_user;
ALTER ROLE db_ddladmin ADD MEMBER crud_user;
GO

-- Create customers table
IF NOT EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'dbo.customers') AND type = 'U')
BEGIN
    CREATE TABLE dbo.customers (
        id INT IDENTITY(1,1) PRIMARY KEY,
        name NVARCHAR(100) NOT NULL,
        email NVARCHAR(120) NOT NULL UNIQUE,
        created_at DATETIME2 DEFAULT GETUTCDATE() NOT NULL
    );
    PRINT 'Table customers created successfully';
END
ELSE
BEGIN
    PRINT 'Table customers already exists';
END
GO

-- Add extended properties for documentation
EXEC sys.sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Customer records for JDBC/ODBC middleware demonstration',
    @level0type = N'SCHEMA', @level0name = N'dbo',
    @level1type = N'TABLE', @level1name = N'customers';

EXEC sys.sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Auto-generated unique customer identifier',
    @level0type = N'SCHEMA', @level0name = N'dbo',
    @level1type = N'TABLE', @level1name = N'customers',
    @level2type = N'COLUMN', @level2name = N'id';

EXEC sys.sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Customer full name (required, max 100 chars)',
    @level0type = N'SCHEMA', @level0name = N'dbo',
    @level1type = N'TABLE', @level1name = N'customers',
    @level2type = N'COLUMN', @level2name = N'name';

EXEC sys.sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Customer email address (required, unique, max 120 chars)',
    @level0type = N'SCHEMA', @level0name = N'dbo',
    @level1type = N'TABLE', @level1name = N'customers',
    @level2type = N'COLUMN', @level2name = N'email';

EXEC sys.sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Timestamp when customer record was created (auto-generated, UTC)',
    @level0type = N'SCHEMA', @level0name = N'dbo',
    @level1type = N'TABLE', @level1name = N'customers',
    @level2type = N'COLUMN', @level2name = N'created_at';
GO

-- Insert sample data for testing
IF NOT EXISTS (SELECT 1 FROM dbo.customers)
BEGIN
    INSERT INTO dbo.customers (name, email) VALUES
        ('Alice Johnson', 'alice@example.com'),
        ('Bob Smith', 'bob@example.com'),
        ('Carol Davis', 'carol@example.com');
    PRINT 'Sample data inserted successfully';
END
ELSE
BEGIN
    PRINT 'Sample data already exists';
END
GO

-- Display confirmation
SELECT 'SQL Server database initialized successfully' AS status;
SELECT 'Sample customers created: ' + CAST(COUNT(*) AS VARCHAR) AS info FROM dbo.customers;
GO
