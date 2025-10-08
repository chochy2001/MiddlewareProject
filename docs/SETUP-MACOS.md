# macOS Setup Guide - ODBC DSN Configuration

This guide explains how to configure an ODBC DSN for SQL Server on macOS.

## Prerequisites

- macOS 11.0 (Big Sur) or later
- Homebrew package manager
- Docker Desktop for Mac (for SQL Server container)

## Step 1: Install ODBC Driver

Install the Microsoft ODBC Driver for SQL Server using Homebrew:

```bash
# Add Microsoft's tap
brew tap microsoft/mssql-release https://github.com/Microsoft/homebrew-mssql-release

# Update Homebrew
brew update

# Install ODBC driver and tools
HOMEBREW_ACCEPT_EULA=Y brew install msodbcsql18 mssql-tools18

# Install unixODBC (if not already installed)
brew install unixodbc
```

## Step 2: Verify Driver Installation

Check that the driver was installed correctly:

```bash
odbcinst -q -d
```

You should see:

```
[ODBC Driver 18 for SQL Server]
```

## Step 3: Locate ODBC Configuration Files

ODBC configuration is stored in these files:

- Driver definitions: `/usr/local/etc/odbcinst.ini`
- DSN definitions: `/usr/local/etc/odbc.ini`

## Step 4: Configure System DSN

### Option A: Automated Configuration (Recommended)

Run the provided configuration script:

```bash
cd /Users/jorgesalgadomiranda/Documents/Apps/proyectoMiddleware
sudo ./deploy/sqlserver/configure-odbc-dsn.sh
```

### Option B: Manual Configuration

Edit `/usr/local/etc/odbc.ini`:

```bash
sudo nano /usr/local/etc/odbc.ini
```

Add the following DSN configuration:

```ini
[SqlServerCrudDB]
Description = SQL Server CRUD Database for Middleware Demo
Driver = ODBC Driver 18 for SQL Server
Server = localhost,1433
Database = CrudDB
TrustServerCertificate = yes
Encrypt = optional
```

Save and exit (`Ctrl+X`, `Y`, `Enter`).

## Step 5: Verify DSN Configuration

List all configured DSNs:

```bash
odbcinst -q -s
```

You should see:

```
[SqlServerCrudDB]
```

## Step 6: Test ODBC Connection

Test the connection using `isql`:

```bash
isql SqlServerCrudDB crud_user CrudPass123!
```

If successful, you'll see:

```
+---------------------------------------+
| Connected!                            |
|                                       |
| sql-statement                         |
| help [tablename]                      |
| quit                                  |
|                                       |
+---------------------------------------+
SQL>
```

Type `quit` to exit.

### Troubleshooting Connection Test

If connection fails:

1. **Ensure SQL Server container is running:**
   ```bash
   docker ps | grep middleware-sqlserver
   ```

2. **Initialize the database:**
   ```bash
   docker exec -it middleware-sqlserver /opt/mssql-tools/bin/sqlcmd \
     -S localhost -U sa -P 'SqlServer2022!' \
     -i /docker-entrypoint-initdb.d/init-sqlserver.sql
   ```

3. **Test container connectivity:**
   ```bash
   docker exec -it middleware-sqlserver /opt/mssql-tools/bin/sqlcmd \
     -S localhost -U crud_user -P 'CrudPass123!' -d CrudDB -Q "SELECT 1"
   ```

## Step 7: Environment Configuration

Create `.env` file in `odbc-sqlserver-api/`:

```bash
cd odbc-sqlserver-api
cp .env.example .env
```

Update `.env`:

```env
ODBC_DSN=SqlServerCrudDB
KAFKA_BOOTSTRAP=localhost:9092
SERVICE_PORT=8082
```

## Python Setup

### Create Virtual Environment

```bash
cd odbc-sqlserver-api
python3 -m venv venv
source venv/bin/activate
```

### Install Dependencies

```bash
pip install --upgrade pip
pip install -r requirements.txt
```

### Verify pyodbc Installation

```bash
python -c "import pyodbc; print(pyodbc.drivers())"
```

You should see `ODBC Driver 18 for SQL Server` in the output.

## Running the ODBC Service

```bash
# Ensure virtual environment is activated
source venv/bin/activate

# Start FastAPI service
uvicorn app.main:app --host 0.0.0.0 --port 8082 --reload
```

## Testing the Service

```bash
# List customers
curl http://localhost:8082/odbc/customers

# Create customer
curl -X POST http://localhost:8082/odbc/customers \
  -H "Content-Type: application/json" \
  -d '{"name":"Test User","email":"test@example.com"}'
```

## Common Issues

### "Driver not found" error

Reinstall the ODBC driver:

```bash
brew reinstall msodbcsql18
```

### Permission denied on config files

Use `sudo` when editing `/usr/local/etc/odbc.ini`:

```bash
sudo nano /usr/local/etc/odbc.ini
```

### SSL/TLS certificate errors

Ensure `TrustServerCertificate = yes` is in your DSN configuration.

### Port already in use (8082)

Check for processes using the port:

```bash
lsof -i :8082
```

## Next Steps

After successful setup:

1. Run the demo script: `./scripts/demo-crud-odbc.sh`
2. Monitor Kafka events: `./scripts/kafka-consumer.sh`
3. Check service health: `curl http://localhost:8082/odbc/health`
