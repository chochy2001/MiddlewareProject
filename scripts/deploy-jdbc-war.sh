#!/bin/bash
# Deploy JDBC WAR file to Tomcat

set -e

echo "=== JDBC WAR Deployment Script ==="
echo ""

# Check if CATALINA_HOME is set
if [ -z "$CATALINA_HOME" ]; then
    echo "Error: CATALINA_HOME is not set"
    echo "Please set CATALINA_HOME to your Tomcat installation directory"
    echo "Example: export CATALINA_HOME=/path/to/tomcat"
    exit 1
fi

echo "Tomcat Home: $CATALINA_HOME"

# Check if Tomcat directory exists
if [ ! -d "$CATALINA_HOME" ]; then
    echo "Error: Tomcat directory not found at $CATALINA_HOME"
    exit 1
fi

# Navigate to JDBC service directory
cd "$(dirname "$0")/../jdbc-oracle-kotlin"

echo ""
echo "Building WAR file..."
./gradlew clean build war

WAR_FILE="build/libs/jdbc-oracle-service.war"

if [ ! -f "$WAR_FILE" ]; then
    echo "Error: WAR file not found at $WAR_FILE"
    exit 1
fi

echo "✓ WAR file built successfully"

# Copy WAR to Tomcat webapps
WEBAPPS_DIR="$CATALINA_HOME/webapps"
TARGET_WAR="$WEBAPPS_DIR/jdbc.war"

echo ""
echo "Deploying to Tomcat..."
echo "Source: $WAR_FILE"
echo "Target: $TARGET_WAR"

cp "$WAR_FILE" "$TARGET_WAR"

echo "✓ WAR file deployed successfully"

echo ""
echo "Deployment complete!"
echo ""
echo "Next steps:"
echo "1. Start Tomcat: \$CATALINA_HOME/bin/catalina.sh run"
echo "2. Check deployment: http://localhost:8080/jdbc/health"
echo "3. View logs: tail -f \$CATALINA_HOME/logs/catalina.out"
echo "4. Test endpoints: ./scripts/demo-crud-jdbc.sh"
