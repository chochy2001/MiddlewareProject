# CRUD JDBC/ODBC + Kafka Middleware System

Academic demonstration project for **Administrador de Servicios de Internet** course showcasing database connectivity and middleware integration.

## Overview

This project demonstrates two parallel customer management services:

- **JDBC Service**: Kotlin service deployed to Tomcat, connecting to Oracle XE via JDBC
- **ODBC Service**: Python FastAPI service connecting to SQL Server via ODBC

Both services publish CRUD events to Apache Kafka for event-driven architecture demonstration.

## Project Structure

```
proyectoMiddleware/
├── jdbc-oracle-kotlin/     # Kotlin JDBC service (Tomcat WAR)
├── odbc-sqlserver-api/     # Python ODBC service (FastAPI)
├── deploy/                 # Infrastructure setup
│   ├── oracle/            # Oracle database init scripts
│   ├── sqlserver/         # SQL Server init scripts
│   └── kafka/             # Kafka setup scripts
├── scripts/               # Demo and deployment scripts
└── docs/                  # Architecture and setup documentation
```

## Quick Start

Follow these steps to set up and run the complete system in approximately 60 minutes.

### Prerequisites

**Required Software**:
- Docker Desktop 4.x+ with Docker Compose
- Java Development Kit (JDK) 17 or higher
- Apache Tomcat 10.x
- Python 3.11+
- Gradle 8.x (or use included Gradle wrapper)

**Platform-Specific Requirements**:
- **Windows**: ODBC Driver 18 for SQL Server (usually pre-installed)
- **macOS**: Homebrew package manager
- **Linux**: Root/sudo access for ODBC driver installation

**System Requirements**:
- 8GB RAM minimum (16GB recommended)
- 10GB free disk space
- Ports available: 1433, 1521, 8080, 8081, 9092

### Step 1: Infrastructure Setup (15 minutes)

**1.1. Start Docker containers**:
```bash
# From project root
docker-compose up -d

# Verify containers are running
docker ps
# You should see: middleware-kafka, middleware-oracle, middleware-sqlserver
```

**1.2. Wait for databases to initialize** (2-3 minutes):
```bash
# Check Oracle health
docker logs middleware-oracle | grep "DATABASE IS READY TO USE"

# Check SQL Server health
docker logs middleware-sqlserver | grep "SQL Server is now ready for client connections"
```

**1.3. Initialize Kafka topic**:
```bash
./deploy/kafka/kafka-init.sh
```

**1.4. Verify infrastructure**:
```bash
# Test Kafka
docker exec middleware-kafka kafka-topics --bootstrap-server localhost:9092 --list

# Test Oracle connection
docker exec -it middleware-oracle sqlplus crud_user/crud_pass@XEPDB1

# Test SQL Server connection (run init script if needed)
docker exec -it middleware-sqlserver /opt/mssql-tools/bin/sqlcmd \
  -S localhost -U sa -P 'SqlServer2022!' \
  -i /docker-entrypoint-initdb.d/init-sqlserver.sql
```

### Step 2: ODBC Configuration (10 minutes)

Configure ODBC DSN for SQL Server connectivity. Choose your platform:

**Windows**:
```bash
# See detailed instructions
cat docs/SETUP-WINDOWS.md

# Quick steps:
# 1. Open odbcad32.exe
# 2. System DSN → Add → ODBC Driver 18 for SQL Server
# 3. Name: SqlServerCrudDB
# 4. Server: localhost,1433
# 5. Database: CrudDB
# 6. Authentication: SQL Server (crud_user / CrudPass123!)
```

**macOS**:
```bash
# Install ODBC driver
brew tap microsoft/mssql-release https://github.com/Microsoft/homebrew-mssql-release
brew update
HOMEBREW_ACCEPT_EULA=Y brew install msodbcsql18 mssql-tools18

# Configure DSN (automated script)
sudo ./deploy/sqlserver/configure-odbc-dsn.sh

# Verify
isql SqlServerCrudDB crud_user CrudPass123!
```

**Linux (Ubuntu/Debian)**:
```bash
# Install ODBC driver
curl https://packages.microsoft.com/keys/microsoft.asc | sudo tee /etc/apt/trusted.gpg.d/microsoft.asc
curl https://packages.microsoft.com/config/ubuntu/22.04/prod.list | sudo tee /etc/apt/sources.list.d/mssql-release.list
sudo apt-get update
sudo ACCEPT_EULA=Y apt-get install -y msodbcsql18 mssql-tools18 unixodbc-dev

# Configure DSN (automated script)
sudo ./deploy/sqlserver/configure-odbc-dsn.sh

# Verify
isql SqlServerCrudDB crud_user CrudPass123!
```

### Step 3: JDBC Service Deployment (10 minutes)

**3.1. Build WAR file**:
```bash
cd jdbc-oracle-kotlin

# Build (first build may take 5-10 minutes for dependency downloads)
./gradlew clean build war

# Verify WAR created
ls -lh build/libs/jdbc-oracle-service.war
```

**3.2. Deploy to Tomcat**:
```bash
# Set CATALINA_HOME if not already set
export CATALINA_HOME=/path/to/apache-tomcat-10.1.x

# Deploy using script
cd ..
./scripts/deploy-jdbc-war.sh

# OR manually copy
cp jdbc-oracle-kotlin/build/libs/jdbc-oracle-service.war $CATALINA_HOME/webapps/jdbc.war
```

**3.3. Start Tomcat and verify**:
```bash
# Start Tomcat
$CATALINA_HOME/bin/catalina.sh run

# In another terminal, test health endpoint
curl http://localhost:8080/jdbc/health

# Expected response:
# {"status":"healthy","database":"connected","kafka":"connected","service":"jdbc"}
```

### Step 4: ODBC Service Deployment (10 minutes)

**4.1. Create Python virtual environment**:
```bash
cd odbc-sqlserver-api

# Create virtual environment
python3 -m venv venv

# Activate
source venv/bin/activate  # macOS/Linux
# OR
.\venv\Scripts\activate   # Windows
```

**4.2. Install dependencies**:
```bash
pip install --upgrade pip
pip install -r requirements.txt

# Verify pyodbc can find driver
python -c "import pyodbc; print(pyodbc.drivers())"
# Should include "ODBC Driver 18 for SQL Server"
```

**4.3. Configure environment**:
```bash
cp .env.example .env

# Edit .env and verify:
# ODBC_DSN=SqlServerCrudDB
# KAFKA_BOOTSTRAP=localhost:9092
# SERVICE_PORT=8081
```

**4.4. Start service and verify**:
```bash
# Start FastAPI service
uvicorn app.main:app --host 0.0.0.0 --port 8081 --reload

# In another terminal, test health endpoint
curl http://localhost:8081/odbc/health

# Expected response:
# {"status":"healthy","database":"connected","kafka":"connected","service":"odbc"}
```

### Step 5: Testing and Verification (15 minutes)

**5.1. Test JDBC service**:
```bash
# Run comprehensive JDBC demo
./scripts/demo-crud-jdbc.sh

# Expected output: All CRUD operations succeed, proper status codes
```

**5.2. Test ODBC service**:
```bash
# Run comprehensive ODBC demo
./scripts/demo-crud-odbc.sh

# Expected output: All CRUD operations succeed, proper status codes
```

**5.3. Monitor Kafka events**:
```bash
# Start Kafka consumer (in separate terminal)
./scripts/kafka-consumer.sh

# Perform operations in services, watch events appear
# Each create/update/delete should publish event to crud-events topic
```

**5.4. Run full system demo**:
```bash
# Complete end-to-end demo with both services
./scripts/demo-full-flow.sh
```

### Verification Checklist

After setup, verify:

- [ ] Kafka topic `crud-events` exists with 3 partitions
- [ ] Oracle database accessible with sample data (3 customers)
- [ ] SQL Server database accessible with sample data (3 customers)
- [ ] JDBC service responds at `http://localhost:8080/jdbc/health`
- [ ] ODBC service responds at `http://localhost:8081/odbc/health`
- [ ] JDBC CRUD operations work (demo script passes)
- [ ] ODBC CRUD operations work (demo script passes)
- [ ] Kafka events published for all mutations
- [ ] No errors in service logs

### Common Issues

**Ports already in use**:
```bash
# Check what's using ports
lsof -i :8080  # Tomcat
lsof -i :8081  # FastAPI
lsof -i :9092  # Kafka

# Kill processes or change ports in configuration
```

**Database connection errors**:
```bash
# Restart containers
docker-compose restart oracle sqlserver

# Check logs
docker logs middleware-oracle
docker logs middleware-sqlserver
```

**Tomcat deployment fails**:
```bash
# Check Tomcat logs
tail -f $CATALINA_HOME/logs/catalina.out

# Verify WAR file permissions
ls -l $CATALINA_HOME/webapps/jdbc.war
```

For detailed troubleshooting, see [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md)

## Documentation

- [Architecture Overview](docs/ARCHITECTURE.md)
- [Setup Guide - Windows](docs/SETUP-WINDOWS.md)
- [Setup Guide - macOS](docs/SETUP-MACOS.md)
- [Setup Guide - Linux](docs/SETUP-LINUX.md)
- [Troubleshooting](docs/TROUBLESHOOTING.md)
- [Kafka Events Schema](docs/KAFKA-EVENTS.md)

## Services

### JDBC Service (Port 8080)

- **Base URL**: `http://localhost:8080/jdbc`
- **Database**: Oracle XE 21c
- **Technology**: Kotlin + Ktor + JDBC + HikariCP

**Endpoints**:
- `GET /customers` - List all customers
- `POST /customers` - Create customer
- `GET /customers/{id}` - Get customer by ID
- `PUT /customers/{id}` - Update customer
- `DELETE /customers/{id}` - Delete customer

### ODBC Service (Port 8081)

- **Base URL**: `http://localhost:8081/odbc`
- **Database**: SQL Server 2022
- **Technology**: Python + FastAPI + pyodbc

**Endpoints**: Same structure as JDBC service

## API Contracts

- [JDBC API Specification](../specs/001-crud-jdbc-odbc/contracts/jdbc-api.yaml)
- [ODBC API Specification](../specs/001-crud-jdbc-odbc/contracts/odbc-api.yaml)
- [Kafka Events Schema](../specs/001-crud-jdbc-odbc/contracts/kafka-events.schema.json)

## License

Academic use only - Demonstration project
