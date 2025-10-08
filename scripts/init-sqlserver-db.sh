#!/bin/bash

# SQL Server Database Initialization Script
# Initializes CrudDB database, tables, and sample data

set -e

echo "==========================================="
echo "SQL Server Database Initialization"
echo "==========================================="
echo ""

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_error() {
    echo -e "${RED}✗ $1${NC}"
}

print_info() {
    echo -e "${YELLOW}ℹ $1${NC}"
}

# Wait for SQL Server to be ready
echo "1. Waiting for SQL Server to be ready..."
MAX_ATTEMPTS=30
ATTEMPT=1

while [ $ATTEMPT -le $MAX_ATTEMPTS ]; do
    if docker exec middleware-sqlserver /opt/mssql-tools/bin/sqlcmd -S localhost -U sa -P 'SqlServer2022!' -Q "SELECT 1" &> /dev/null; then
        print_success "SQL Server is ready"
        break
    fi

    echo -n "."
    sleep 2
    ATTEMPT=$((ATTEMPT + 1))

    if [ $ATTEMPT -gt $MAX_ATTEMPTS ]; then
        print_error "SQL Server failed to start after $MAX_ATTEMPTS attempts"
        exit 1
    fi
done
echo ""

# Execute initialization script
echo "2. Executing initialization script..."
docker exec -i middleware-sqlserver /opt/mssql-tools/bin/sqlcmd -S localhost -U sa -P 'SqlServer2022!' < deploy/sqlserver/init-sqlserver.sql

if [ $? -eq 0 ]; then
    print_success "Database initialized successfully"
else
    print_error "Database initialization failed"
    exit 1
fi
echo ""

# Verify database creation
echo "3. Verifying database..."
VERIFICATION=$(docker exec middleware-sqlserver /opt/mssql-tools/bin/sqlcmd -S localhost -U sa -P 'SqlServer2022!' -Q "
USE CrudDB;
SELECT 'Database: ' + DB_NAME() AS info
UNION ALL
SELECT 'Tables: ' + CAST(COUNT(*) AS VARCHAR) FROM sys.tables WHERE name = 'customers'
UNION ALL
SELECT 'Customers: ' + CAST(COUNT(*) AS VARCHAR) FROM dbo.customers
" -h -1 2>/dev/null)

if echo "$VERIFICATION" | grep -q "Database: CrudDB"; then
    print_success "Verification successful"
    echo "$VERIFICATION"
else
    print_error "Verification failed"
fi
echo ""

echo "==========================================="
print_success "SQL Server initialization completed!"
echo "==========================================="
echo ""
print_info "Connection details:"
echo "  Server:   localhost:1433"
echo "  Database: CrudDB"
echo "  User:     crud_user"
echo "  Password: CrudPass123!"
