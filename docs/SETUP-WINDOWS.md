# Windows Setup Guide - ODBC DSN Configuration

This guide explains how to configure an ODBC DSN for SQL Server on Windows.

## Prerequisites

- Windows 10/11
- SQL Server ODBC Driver 18 (usually pre-installed)
- Docker Desktop for Windows (for SQL Server container)

## Step 1: Install ODBC Driver (if needed)

The ODBC Driver for SQL Server is usually pre-installed on Windows. To verify or install:

1. Download from: https://learn.microsoft.com/en-us/sql/connect/odbc/download-odbc-driver-for-sql-server
2. Run the installer: `msodbcsql.msi`
3. Follow the installation wizard

## Step 2: Open ODBC Data Source Administrator

### For 64-bit applications (recommended):

1. Press `Win + R` to open Run dialog
2. Type: `odbcad32.exe`
3. Press Enter

### For 32-bit applications:

1. Press `Win + R` to open Run dialog
2. Type: `C:\Windows\SysWOW64\odbcad32.exe`
3. Press Enter

## Step 3: Create System DSN

1. In ODBC Data Source Administrator, click the **System DSN** tab
2. Click **Add...**
3. Select **ODBC Driver 18 for SQL Server** from the list
4. Click **Finish**

## Step 4: Configure DSN

### General Settings:

- **Name**: `SqlServerCrudDB`
- **Description**: `SQL Server CRUD Database for Middleware Demo`
- **Server**: `localhost,1433`

Click **Next**.

### Authentication:

- Select: **With SQL Server authentication**
- **Login ID**: `crud_user`
- **Password**: `CrudPass123!`

Click **Next**.

### Database Settings:

- Check: **Change the default database to:**
- Select: `CrudDB`

Click **Next**.

### Advanced Settings:

- Check: **Use strong encryption for data**
- Check: **Trust server certificate**

Click **Finish**.

## Step 5: Test Connection

1. In the configuration summary window, click **Test Data Source**
2. You should see: **TESTS COMPLETED SUCCESSFULLY!**
3. If the test fails:
   - Ensure SQL Server container is running: `docker ps`
   - Verify the database is initialized (see main README)
   - Check firewall settings (port 1433 should be open)

Click **OK** to save the DSN.

## Step 6: Verify DSN

To verify the DSN was created correctly:

1. Open Command Prompt
2. Run: `odbcad32.exe`
3. Check the System DSN tab for `SqlServerCrudDB`

## Environment Configuration

Update your `.env` file in the `odbc-sqlserver-api/` directory:

```env
ODBC_DSN=SqlServerCrudDB
KAFKA_BOOTSTRAP=localhost:9092
SERVICE_PORT=8081
```

## Troubleshooting

### Connection fails with "Cannot open database"

The database may not be initialized. Run:

```powershell
docker exec -it middleware-sqlserver /opt/mssql-tools/bin/sqlcmd -S localhost -U sa -P "SqlServer2022!" -i /docker-entrypoint-initdb.d/init-sqlserver.sql
```

### Driver not found

Install the ODBC Driver 18 for SQL Server from Microsoft's website (link in Step 1).

### Certificate errors

Ensure "Trust server certificate" is enabled in the DSN configuration (Step 4).

### Port already in use

Check if another SQL Server instance is running on port 1433:

```powershell
netstat -ano | findstr :1433
```

## Next Steps

After configuring the DSN:

1. Navigate to `odbc-sqlserver-api/`
2. Install Python dependencies: `pip install -r requirements.txt`
3. Start the ODBC service: `uvicorn app.main:app --host 0.0.0.0 --port 8081`
4. Test the endpoints: `curl http://localhost:8081/odbc/customers`
