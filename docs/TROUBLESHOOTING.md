# Troubleshooting Guide

This guide covers common issues and their solutions for the CRUD JDBC/ODBC + Kafka Middleware System.

## Table of Contents

1. [Docker and Infrastructure Issues](#docker-and-infrastructure-issues)
2. [Oracle Database Issues](#oracle-database-issues)
3. [SQL Server and ODBC Issues](#sql-server-and-odbc-issues)
4. [Kafka Issues](#kafka-issues)
5. [JDBC Service Issues](#jdbc-service-issues)
6. [ODBC Service Issues](#odbc-service-issues)
7. [Network and Port Issues](#network-and-port-issues)
8. [General Debugging Tips](#general-debugging-tips)

---

## Docker and Infrastructure Issues

### Issue 1: Docker containers won't start

**Symptoms**:
```bash
$ docker-compose up -d
ERROR: Cannot start service kafka: driver failed
```

**Solutions**:

1. **Check Docker Desktop is running**:
```bash
docker info
# Should show server information
```

2. **Restart Docker Desktop**:
- macOS/Windows: Quit and reopen Docker Desktop
- Linux: `sudo systemctl restart docker`

3. **Check disk space**:
```bash
df -h
# Ensure at least 10GB free
```

4. **Remove old containers and volumes**:
```bash
docker-compose down -v
docker system prune -a --volumes
docker-compose up -d
```

### Issue 2: Containers start but aren't healthy

**Symptoms**:
```bash
$ docker ps
CONTAINER ID   STATUS
abc123         Up 2 minutes (unhealthy)
```

**Solutions**:

1. **Check container logs**:
```bash
docker logs middleware-kafka
docker logs middleware-oracle
docker logs middleware-sqlserver
```

2. **Verify healthcheck scripts**:
```bash
# Oracle
docker exec middleware-oracle healthcheck.sh

# SQL Server
docker exec middleware-sqlserver /opt/mssql-tools/bin/sqlcmd -S localhost -U sa -P 'SqlServer2022!' -Q 'SELECT 1'
```

3. **Wait longer for initialization**:
- Oracle can take 3-5 minutes on first start
- SQL Server takes 2-3 minutes
- Check logs for "ready" messages

### Issue 3: Port conflicts

**Symptoms**:
```
ERROR: for kafka  Cannot start service kafka: Ports are not available: exposing port TCP 0.0.0.0:9092 -> 0.0.0.0:0: listen tcp 0.0.0.0:9092: bind: address already in use
```

**Solutions**:

1. **Find what's using the port**:
```bash
# macOS/Linux
lsof -i :9092
lsof -i :1521
lsof -i :1433
lsof -i :8080
lsof -i :8082

# Windows
netstat -ano | findstr :9092
```

2. **Kill the process**:
```bash
# macOS/Linux
kill -9 <PID>

# Windows
taskkill /PID <PID> /F
```

3. **Change ports in docker-compose.yml**:
```yaml
ports:
  - "9093:9092"  # Changed host port from 9092 to 9093
```

---

## Oracle Database Issues

### Issue 4: Oracle connection refused

**Symptoms**:
```
ORA-12541: TNS:no listener
```

**Solutions**:

1. **Check Oracle container is running**:
```bash
docker ps | grep middleware-oracle
```

2. **Verify listener is up**:
```bash
docker exec middleware-oracle lsnrctl status
```

3. **Check database is ready**:
```bash
docker logs middleware-oracle | grep "DATABASE IS READY"
```

4. **Test connection**:
```bash
docker exec -it middleware-oracle sqlplus crud_user/crud_pass@XEPDB1
```

### Issue 5: Oracle authentication fails

**Symptoms**:
```
ORA-01017: invalid username/password; logon denied
```

**Solutions**:

1. **Verify credentials**:
- Default user: `crud_user`
- Default password: `crud_pass`
- Check `.env` file matches

2. **Recreate user** (if needed):
```bash
docker exec -it middleware-oracle sqlplus sys/oracle@XEPDB1 as sysdba

SQL> ALTER SESSION SET "_ORACLE_SCRIPT"=true;
SQL> DROP USER crud_user CASCADE;
SQL> CREATE USER crud_user IDENTIFIED BY crud_pass;
SQL> GRANT CONNECT, RESOURCE TO crud_user;
SQL> GRANT CREATE SESSION TO crud_user;
SQL> GRANT UNLIMITED TABLESPACE TO crud_user;
```

### Issue 6: Table not found in Oracle

**Symptoms**:
```
ORA-00942: table or view does not exist
```

**Solutions**:

1. **Run initialization script**:
```bash
docker exec -it middleware-oracle sqlplus crud_user/crud_pass@XEPDB1 @/docker-entrypoint-initdb.d/init-oracle.sql
```

2. **Verify table exists**:
```bash
docker exec -it middleware-oracle sqlplus crud_user/crud_pass@XEPDB1

SQL> SELECT table_name FROM user_tables;
SQL> DESC customers;
```

---

## SQL Server and ODBC Issues

### Issue 7: SQL Server connection fails

**Symptoms**:
```
Sqlcmd: Error: Microsoft ODBC Driver 18 for SQL Server : Login timeout expired
```

**Solutions**:

1. **Check SQL Server container**:
```bash
docker ps | grep middleware-sqlserver
docker logs middleware-sqlserver
```

2. **Wait for SQL Server to be ready**:
```bash
docker logs middleware-sqlserver | grep "SQL Server is now ready for client connections"
```

3. **Test connection**:
```bash
docker exec -it middleware-sqlserver /opt/mssql-tools/bin/sqlcmd \
  -S localhost -U sa -P 'SqlServer2022!' -Q "SELECT @@VERSION"
```

### Issue 8: ODBC DSN not found

**Symptoms**:
```
pyodbc.Error: ('IM002', '[IM002] [unixODBC][Driver Manager]Data source name not found')
```

**Solutions**:

1. **List available DSNs**:
```bash
odbcinst -q -s
```

2. **Verify driver is installed**:
```bash
odbcinst -q -d
# Should show "ODBC Driver 18 for SQL Server"
```

3. **Recreate DSN**:

**macOS/Linux**:
```bash
sudo ./deploy/sqlserver/configure-odbc-dsn.sh
```

**Windows**:
- Run `odbcad32.exe`
- System DSN → Add → ODBC Driver 18 for SQL Server
- Name: `SqlServerCrudDB`

4. **Check DSN file** (macOS/Linux):
```bash
# macOS
cat /usr/local/etc/odbc.ini

# Linux
cat /etc/odbc.ini
```

### Issue 9: ODBC certificate errors

**Symptoms**:
```
SSL Provider: [error:1416F086:SSL routines:tls_process_server_certificate:certificate verify failed:self signed certificate]
```

**Solutions**:

1. **Add TrustServerCertificate to DSN**:

Edit `/usr/local/etc/odbc.ini` (macOS) or `/etc/odbc.ini` (Linux):
```ini
[SqlServerCrudDB]
TrustServerCertificate = yes
Encrypt = optional
```

2. **Test connection**:
```bash
isql SqlServerCrudDB crud_user CrudPass123!
```

### Issue 10: Database not initialized in SQL Server

**Symptoms**:
```
Invalid object name 'customers'
```

**Solutions**:

1. **Run initialization script manually**:
```bash
docker exec -it middleware-sqlserver /opt/mssql-tools/bin/sqlcmd \
  -S localhost -U sa -P 'SqlServer2022!' \
  -i /docker-entrypoint-initdb.d/init-sqlserver.sql
```

2. **Verify database and table exist**:
```bash
docker exec -it middleware-sqlserver /opt/mssql-tools/bin/sqlcmd \
  -S localhost -U crud_user -P 'CrudPass123!' -d CrudDB \
  -Q "SELECT name FROM sys.tables"
```

---

## Kafka Issues

### Issue 11: Kafka topic not found

**Symptoms**:
```
WARN [Producer] Error while fetching metadata with correlation id: UNKNOWN_TOPIC_OR_PARTITION
```

**Solutions**:

1. **List topics**:
```bash
docker exec middleware-kafka kafka-topics --bootstrap-server localhost:9092 --list
```

2. **Create topic**:
```bash
./deploy/kafka/kafka-init.sh
```

3. **Verify topic created**:
```bash
docker exec middleware-kafka kafka-topics \
  --bootstrap-server localhost:9092 \
  --describe --topic crud-events
```

### Issue 12: Kafka connection refused

**Symptoms**:
```
ERROR [KafkaProducer] Failed to send event: Connection refused
```

**Solutions**:

1. **Check Kafka is running**:
```bash
docker ps | grep middleware-kafka
```

2. **Verify Kafka is ready**:
```bash
docker exec middleware-kafka kafka-broker-api-versions --bootstrap-server localhost:9092
```

3. **Check network connectivity**:
```bash
# From service container
telnet localhost 9092

# Or using nc
nc -zv localhost 9092
```

---

## JDBC Service Issues

### Issue 13: Gradle build fails

**Symptoms**:
```
Could not resolve all dependencies for configuration ':compileClasspath'
```

**Solutions**:

1. **Check internet connection**:
```bash
ping repo.maven.apache.org
```

2. **Clean Gradle cache**:
```bash
cd jdbc-oracle-kotlin
./gradlew clean --refresh-dependencies
```

3. **Delete Gradle cache**:
```bash
rm -rf ~/.gradle/caches
./gradlew clean build
```

### Issue 14: Tomcat deployment fails

**Symptoms**:
```
SEVERE: Error deploying web application
```

**Solutions**:

1. **Check Tomcat logs**:
```bash
tail -f $CATALINA_HOME/logs/catalina.out
tail -f $CATALINA_HOME/logs/localhost*.log
```

2. **Verify WAR file**:
```bash
ls -lh $CATALINA_HOME/webapps/jdbc.war
unzip -l $CATALINA_HOME/webapps/jdbc.war | grep Application.class
```

3. **Check CATALINA_HOME permissions**:
```bash
ls -ld $CATALINA_HOME/webapps
# Should be writable by current user
```

4. **Redeploy**:
```bash
rm -rf $CATALINA_HOME/webapps/jdbc*
./scripts/deploy-jdbc-war.sh
```

### Issue 15: JDBC service health check fails

**Symptoms**:
```bash
$ curl http://localhost:8080/jdbc/health
{"status":"unhealthy","error":"Connection refused"}
```

**Solutions**:

1. **Check Tomcat is running**:
```bash
ps aux | grep tomcat
```

2. **Verify Oracle connection from Tomcat**:
- Check Tomcat logs for connection errors
- Ensure `.env` file is in Tomcat working directory or set environment variables

3. **Test Oracle connectivity**:
```bash
docker exec -it middleware-oracle sqlplus crud_user/crud_pass@XEPDB1
```

---

## ODBC Service Issues

### Issue 16: Python dependencies installation fails

**Symptoms**:
```
error: Microsoft Visual C++ 14.0 or greater is required
```

**Solutions**:

**Windows**:
1. Install Microsoft C++ Build Tools
2. Download from: https://visualstudio.microsoft.com/visual-cpp-build-tools/

**macOS**:
```bash
xcode-select --install
```

**Linux**:
```bash
sudo apt-get install python3-dev build-essential
```

### Issue 17: pyodbc can't find ODBC driver

**Symptoms**:
```python
>>> import pyodbc; pyodbc.drivers()
[]
```

**Solutions**:

**macOS**:
```bash
brew reinstall msodbcsql18
python -c "import pyodbc; print(pyodbc.drivers())"
```

**Linux**:
```bash
sudo apt-get install --reinstall msodbcsql18
```

**Verify driver path**:
```bash
# Check odbcinst.ini
cat /etc/odbcinst.ini  # Linux
cat /usr/local/etc/odbcinst.ini  # macOS
```

### Issue 18: FastAPI service won't start

**Symptoms**:
```
ModuleNotFoundError: No module named 'app'
```

**Solutions**:

1. **Ensure virtual environment is activated**:
```bash
which python
# Should show path in venv/bin/python
```

2. **Reinstall dependencies**:
```bash
pip install -r requirements.txt
```

3. **Run from correct directory**:
```bash
pwd
# Should be /path/to/odbc-sqlserver-api
uvicorn app.main:app --reload
```

---

## Network and Port Issues

### Issue 19: Services can't communicate with Kafka

**Symptoms**:
```
Connection refused to localhost:9092
```

**Solutions**:

1. **Check Docker network**:
```bash
docker network inspect middleware_middleware-network
```

2. **Verify Kafka bootstrap servers** in configuration:
- JDBC: Check `KAFKA_BOOTSTRAP` in `.env`
- ODBC: Check `KAFKA_BOOTSTRAP` in `.env`
- Should be `localhost:9092` for services running on host

### Issue 20: Can't access service from browser/curl

**Symptoms**:
```bash
$ curl http://localhost:8080/jdbc/customers
curl: (7) Failed to connect to localhost port 8080
```

**Solutions**:

1. **Check service is running**:
```bash
# JDBC (Tomcat)
ps aux | grep tomcat

# ODBC (Uvicorn)
ps aux | grep uvicorn
```

2. **Verify port binding**:
```bash
netstat -an | grep LISTEN | grep 8080
netstat -an | grep LISTEN | grep 8082
```

3. **Check firewall**:

**macOS**:
```bash
sudo /usr/libexec/ApplicationFirewall/socketfilterfw --getglobalstate
```

**Linux**:
```bash
sudo ufw status
```

---

## General Debugging Tips

### Enable Debug Logging

**JDBC Service** - Edit `logback.xml`:
```xml
<logger name="com.academic.jdbc" level="DEBUG"/>
```

**ODBC Service** - Add to `main.py`:
```python
import logging
logging.basicConfig(level=logging.DEBUG)
```

### Monitor Kafka Events in Real-Time

```bash
./scripts/kafka-consumer.sh
```

### Check Database Data

**Oracle**:
```bash
docker exec -it middleware-oracle sqlplus crud_user/crud_pass@XEPDB1

SQL> SELECT * FROM customers;
SQL> SELECT COUNT(*) FROM customers;
```

**SQL Server**:
```bash
docker exec -it middleware-sqlserver /opt/mssql-tools/bin/sqlcmd \
  -S localhost -U crud_user -P 'CrudPass123!' -d CrudDB \
  -Q "SELECT * FROM customers"
```

### Test Individual Components

**Test Oracle JDBC**:
```bash
cd jdbc-oracle-kotlin
./gradlew run
# Will start embedded server on port 8080
```

**Test ODBC Connection**:
```python
import pyodbc
conn = pyodbc.connect('DSN=SqlServerCrudDB;UID=crud_user;PWD=CrudPass123!')
cursor = conn.cursor()
cursor.execute("SELECT COUNT(*) FROM customers")
print(cursor.fetchone())
```

### Clean Restart

If all else fails, complete reset:

```bash
# Stop everything
docker-compose down -v
$CATALINA_HOME/bin/shutdown.sh
pkill -f uvicorn

# Clean data
rm -rf ~/.gradle/caches
rm -rf venv/

# Start fresh
docker-compose up -d
sleep 30
./deploy/kafka/kafka-init.sh
```

### Get Help

1. **Check logs first**: Most issues are logged with helpful error messages
2. **Verify prerequisites**: Ensure all required software is installed
3. **Test in isolation**: Verify each component works independently
4. **Review documentation**: Check API contracts and architecture docs
5. **Create minimal reproduction**: Isolate the issue to smallest failing case

### Useful Commands Reference

```bash
# Docker
docker ps -a                    # List all containers
docker logs -f <container>      # Follow logs
docker exec -it <container> sh  # Shell into container
docker-compose restart          # Restart all services

# Kafka
kafka-topics --list
kafka-console-consumer          # Read messages
kafka-console-producer          # Write messages

# Database
sqlplus user/pass@db            # Oracle CLI
sqlcmd -S host -U user -P pass  # SQL Server CLI
isql DSN user pass              # ODBC test

# Services
curl -v http://localhost:8080/jdbc/health
curl -X POST http://localhost:8080/jdbc/customers -H "Content-Type: application/json" -d '{"name":"Test","email":"test@example.com"}'
```

For additional help, consult:
- [Architecture Documentation](ARCHITECTURE.md)
- Platform Setup Guides: [Windows](SETUP-WINDOWS.md), [macOS](SETUP-MACOS.md), [Linux](SETUP-LINUX.md)
- API Contracts: `specs/001-crud-jdbc-odbc/contracts/` (not included in this repository)
