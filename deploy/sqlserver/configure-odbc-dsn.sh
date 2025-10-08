#!/bin/bash
# ODBC DSN Configuration Script for Linux/macOS
# Configures a System DSN for SQL Server ODBC connectivity

set -e

DSN_NAME="SqlServerCrudDB"
SERVER="localhost"
PORT="1433"
DATABASE="CrudDB"
DRIVER_NAME="ODBC Driver 18 for SQL Server"

echo "=== ODBC DSN Configuration Script ==="
echo ""
echo "This script will help configure an ODBC DSN for SQL Server."
echo "DSN Name: $DSN_NAME"
echo "Server: $SERVER:$PORT"
echo "Database: $DATABASE"
echo ""

# Detect OS
if [[ "$OSTYPE" == "linux-gnu"* ]]; then
    OS="linux"
    ODBC_INI="/etc/odbc.ini"
    ODBCINST_INI="/etc/odbcinst.ini"
elif [[ "$OSTYPE" == "darwin"* ]]; then
    OS="macos"
    ODBC_INI="/usr/local/etc/odbc.ini"
    ODBCINST_INI="/usr/local/etc/odbcinst.ini"
else
    echo "Unsupported OS. This script is for Linux and macOS only."
    echo "For Windows, use ODBC Data Source Administrator (odbcad32.exe)"
    exit 1
fi

echo "Detected OS: $OS"
echo ""

# Check if driver is installed
echo "Checking for ODBC driver..."
if odbcinst -q -d | grep -q "$DRIVER_NAME"; then
    echo "✓ Driver '$DRIVER_NAME' is installed"
else
    echo "✗ Driver '$DRIVER_NAME' not found"
    echo ""
    echo "Installation instructions:"
    if [[ "$OS" == "macos" ]]; then
        echo "  brew tap microsoft/mssql-release https://github.com/Microsoft/homebrew-mssql-release"
        echo "  brew update"
        echo "  HOMEBREW_ACCEPT_EULA=Y brew install msodbcsql18 mssql-tools18"
    else
        echo "  Follow instructions at: https://learn.microsoft.com/en-us/sql/connect/odbc/linux-mac/installing-the-microsoft-odbc-driver-for-sql-server"
    fi
    exit 1
fi

echo ""
echo "Configuring DSN in $ODBC_INI..."

# Create or update DSN configuration
DSN_CONFIG="[$DSN_NAME]
Description = SQL Server CRUD Database for Middleware Demo
Driver = $DRIVER_NAME
Server = $SERVER,$PORT
Database = $DATABASE
TrustServerCertificate = yes
Encrypt = optional"

# Check if DSN already exists
if grep -q "^\[$DSN_NAME\]" "$ODBC_INI" 2>/dev/null; then
    echo "DSN '$DSN_NAME' already exists in $ODBC_INI"
    echo "To update, manually edit $ODBC_INI or remove the existing entry."
else
    echo "$DSN_CONFIG" | sudo tee -a "$ODBC_INI" > /dev/null
    echo "✓ DSN '$DSN_NAME' configured successfully"
fi

echo ""
echo "Verifying DSN configuration..."
if odbcinst -q -s | grep -q "$DSN_NAME"; then
    echo "✓ DSN '$DSN_NAME' is registered"
else
    echo "✗ DSN registration failed. Check $ODBC_INI for errors."
    exit 1
fi

echo ""
echo "Testing ODBC connection..."
echo "You can test the connection with:"
echo "  isql $DSN_NAME crud_user CrudPass123!"
echo ""
echo "Configuration complete!"
echo ""
echo "Next steps:"
echo "1. Ensure SQL Server container is running: docker ps"
echo "2. Initialize the database: docker exec -it middleware-sqlserver /opt/mssql-tools/bin/sqlcmd -S localhost -U sa -P 'SqlServer2022!' -i /docker-entrypoint-initdb.d/init-sqlserver.sql"
echo "3. Update your .env file with: ODBC_DSN=$DSN_NAME"
