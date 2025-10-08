# Linux Setup Guide - ODBC DSN Configuration

This guide explains how to configure an ODBC DSN for SQL Server on Linux (Ubuntu/Debian).

## Prerequisites

- Ubuntu 20.04+ or Debian 11+
- Docker (for SQL Server container)
- Root or sudo access

## Step 1: Install ODBC Driver

### Ubuntu 22.04 / Debian 11+

```bash
# Update package list
sudo apt-get update

# Install curl if not present
sudo apt-get install -y curl

# Add Microsoft repository
curl https://packages.microsoft.com/keys/microsoft.asc | sudo tee /etc/apt/trusted.gpg.d/microsoft.asc
curl https://packages.microsoft.com/config/ubuntu/22.04/prod.list | sudo tee /etc/apt/sources.list.d/mssql-release.list

# Update package list
sudo apt-get update

# Install ODBC driver and tools
sudo ACCEPT_EULA=Y apt-get install -y msodbcsql18 mssql-tools18 unixodbc-dev

# Add tools to PATH
echo 'export PATH="$PATH:/opt/mssql-tools18/bin"' >> ~/.bashrc
source ~/.bashrc
```

### Ubuntu 20.04

For Ubuntu 20.04, use:

```bash
curl https://packages.microsoft.com/config/ubuntu/20.04/prod.list | sudo tee /etc/apt/sources.list.d/mssql-release.list
```

## Step 2: Verify Driver Installation

Check installed ODBC drivers:

```bash
odbcinst -q -d
```

Expected output:

```
[ODBC Driver 18 for SQL Server]
```

## Step 3: ODBC Configuration Files

ODBC configuration is stored in:

- Driver definitions: `/etc/odbcinst.ini`
- System DSNs: `/etc/odbc.ini`
- User DSNs: `~/.odbc.ini`

## Step 4: Configure System DSN

### Option A: Automated Configuration (Recommended)

Run the provided configuration script:

```bash
cd /Users/jorgesalgadomiranda/Documents/Apps/proyectoMiddleware
sudo ./deploy/sqlserver/configure-odbc-dsn.sh
```

### Option B: Manual Configuration

Edit `/etc/odbc.ini`:

```bash
sudo nano /etc/odbc.ini
```

Add the DSN configuration:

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

List configured system DSNs:

```bash
odbcinst -q -s
```

Expected output:

```
[SqlServerCrudDB]
```

## Step 6: Test ODBC Connection

### Using isql

```bash
isql SqlServerCrudDB crud_user CrudPass123!
```

Successful connection shows:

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

### Using sqlcmd (alternative)

```bash
/opt/mssql-tools18/bin/sqlcmd -S localhost,1433 \
  -U crud_user -P 'CrudPass123!' -d CrudDB \
  -Q "SELECT TOP 3 * FROM customers"
```

## Troubleshooting Connection

### SQL Server container not running

Check container status:

```bash
docker ps | grep middleware-sqlserver
```

Start if needed:

```bash
docker-compose up -d sqlserver
```

### Database not initialized

Initialize the database:

```bash
docker exec -it middleware-sqlserver /opt/mssql-tools/bin/sqlcmd \
  -S localhost -U sa -P 'SqlServer2022!' \
  -i /docker-entrypoint-initdb.d/init-sqlserver.sql
```

### Connection timeout

Check if port 1433 is accessible:

```bash
telnet localhost 1433
```

Or using nc:

```bash
nc -zv localhost 1433
```

### SSL/TLS errors

Ensure `TrustServerCertificate = yes` is in the DSN configuration.

## Step 7: Python Environment Setup

### Install Python and pip

```bash
sudo apt-get install -y python3 python3-pip python3-venv
```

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

### Verify pyodbc

```bash
python -c "import pyodbc; print('Drivers:', pyodbc.drivers())"
```

Expected output includes `ODBC Driver 18 for SQL Server`.

## Step 8: Environment Configuration

Create `.env` file:

```bash
cd odbc-sqlserver-api
cp .env.example .env
nano .env
```

Configure:

```env
ODBC_DSN=SqlServerCrudDB
KAFKA_BOOTSTRAP=localhost:9092
SERVICE_PORT=8082
```

## Running the ODBC Service

```bash
# Activate virtual environment
source venv/bin/activate

# Start FastAPI service
uvicorn app.main:app --host 0.0.0.0 --port 8082 --reload
```

Service will be available at: `http://localhost:8082`

## Testing the Service

### Health Check

```bash
curl http://localhost:8082/odbc/health
```

### List Customers

```bash
curl http://localhost:8082/odbc/customers
```

### Create Customer

```bash
curl -X POST http://localhost:8082/odbc/customers \
  -H "Content-Type: application/json" \
  -d '{"name":"Linux Test User","email":"linux@example.com"}'
```

### Get Customer by ID

```bash
curl http://localhost:8082/odbc/customers/1
```

## Common Issues

### "libodbc.so.2: cannot open shared object file"

Install unixODBC:

```bash
sudo apt-get install -y unixodbc unixodbc-dev
```

### Permission denied on /etc/odbc.ini

Use sudo:

```bash
sudo nano /etc/odbc.ini
```

### "Driver not found" in Python

Reinstall ODBC driver:

```bash
sudo apt-get install --reinstall msodbcsql18
```

Verify driver path in `/etc/odbcinst.ini`.

### Port 8082 already in use

Find process using the port:

```bash
sudo lsof -i :8082
```

Kill if needed:

```bash
sudo kill -9 <PID>
```

## Systemd Service (Optional)

Create a systemd service for automatic startup:

```bash
sudo nano /etc/systemd/system/odbc-service.service
```

Content:

```ini
[Unit]
Description=ODBC SQL Server FastAPI Service
After=network.target docker.service

[Service]
Type=simple
User=your-username
WorkingDirectory=/path/to/odbc-sqlserver-api
Environment="PATH=/path/to/odbc-sqlserver-api/venv/bin"
ExecStart=/path/to/odbc-sqlserver-api/venv/bin/uvicorn app.main:app --host 0.0.0.0 --port 8082
Restart=always

[Install]
WantedBy=multi-user.target
```

Enable and start:

```bash
sudo systemctl daemon-reload
sudo systemctl enable odbc-service
sudo systemctl start odbc-service
```

## Next Steps

After successful setup:

1. Run demo script: `./scripts/demo-crud-odbc.sh`
2. Monitor Kafka events: `./scripts/kafka-consumer.sh`
3. Review logs: `tail -f logs/odbc-service.log`
