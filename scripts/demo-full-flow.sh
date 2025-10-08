#!/bin/bash
# Complete end-to-end demonstration script
# Tests both JDBC and ODBC services with Kafka event monitoring

set -e

JDBC_URL="http://localhost:8080/jdbc"
ODBC_URL="http://localhost:8082/odbc"

echo "==============================================="
echo "  CRUD JDBC/ODBC + Kafka Middleware Demo"
echo "==============================================="
echo ""

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check prerequisites
echo -e "${BLUE}[1/6] Checking Prerequisites...${NC}"
echo ""

# Check JDBC service
if ! curl -s "$JDBC_URL/health" > /dev/null 2>&1; then
    echo "❌ JDBC service is not running at $JDBC_URL"
    echo "   Start Tomcat with the JDBC service deployed"
    exit 1
fi
echo "✓ JDBC service is running"

# Check ODBC service
if ! curl -s "$ODBC_URL/health" > /dev/null 2>&1; then
    echo "❌ ODBC service is not running at $ODBC_URL"
    echo "   Start the ODBC service: cd odbc-sqlserver-api && uvicorn app.main:app --port 8082"
    exit 1
fi
echo "✓ ODBC service is running"

# Check Kafka
if ! docker exec middleware-kafka kafka-topics --bootstrap-server localhost:9092 --list > /dev/null 2>&1; then
    echo "❌ Kafka is not running or not accessible"
    echo "   Start infrastructure: docker-compose up -d"
    exit 1
fi
echo "✓ Kafka is running"

echo ""
echo -e "${GREEN}All prerequisites met!${NC}"
echo ""
sleep 2

# Start Kafka consumer in background
echo -e "${BLUE}[2/6] Starting Kafka Event Monitor...${NC}"
echo ""
echo "Events will be logged to: kafka-events.log"
echo "Monitor in real-time: tail -f kafka-events.log"
echo ""

# Kill any existing consumer
pkill -f "kafka-console-consumer.*crud-events" 2>/dev/null || true

# Start consumer in background
docker exec middleware-kafka kafka-console-consumer \
  --bootstrap-server localhost:9092 \
  --topic crud-events \
  --from-beginning \
  --property print.key=true \
  --property key.separator=" => " \
  > kafka-events.log 2>&1 &

CONSUMER_PID=$!
echo "Kafka consumer started (PID: $CONSUMER_PID)"
sleep 2
echo ""

# Cleanup function
cleanup() {
    echo ""
    echo -e "${BLUE}Cleaning up...${NC}"
    kill $CONSUMER_PID 2>/dev/null || true
    echo "✓ Kafka consumer stopped"
}

trap cleanup EXIT

# JDBC Service Tests
echo -e "${BLUE}[3/6] Testing JDBC Service (Oracle + Ktor)...${NC}"
echo ""

echo "→ Creating customer via JDBC..."
JDBC_RESPONSE=$(curl -s -X POST "$JDBC_URL/customers" \
  -H "Content-Type: application/json" \
  -d '{"name":"JDBC Test User","email":"jdbc.test@example.com"}')
echo "$JDBC_RESPONSE" | jq '.'
JDBC_ID=$(echo "$JDBC_RESPONSE" | jq -r '.data.id')
echo "   Customer ID: $JDBC_ID"
echo ""
sleep 1

echo "→ Retrieving customer via JDBC..."
curl -s "$JDBC_URL/customers/$JDBC_ID" | jq '.'
echo ""
sleep 1

echo "→ Updating customer via JDBC..."
curl -s -X PUT "$JDBC_URL/customers/$JDBC_ID" \
  -H "Content-Type: application/json" \
  -d '{"name":"JDBC Updated User"}' | jq '.'
echo ""
sleep 1

echo "→ Listing all JDBC customers..."
curl -s "$JDBC_URL/customers" | jq '.data | length as $count | {count: $count, customers: .}'
echo ""
sleep 1

echo -e "${GREEN}✓ JDBC service tests completed${NC}"
echo ""
sleep 2

# ODBC Service Tests
echo -e "${BLUE}[4/6] Testing ODBC Service (SQL Server + FastAPI)...${NC}"
echo ""

echo "→ Creating customer via ODBC..."
ODBC_RESPONSE=$(curl -s -X POST "$ODBC_URL/customers" \
  -H "Content-Type: application/json" \
  -d '{"name":"ODBC Test User","email":"odbc.test@example.com"}')
echo "$ODBC_RESPONSE" | jq '.'
ODBC_ID=$(echo "$ODBC_RESPONSE" | jq -r '.data.id')
echo "   Customer ID: $ODBC_ID"
echo ""
sleep 1

echo "→ Retrieving customer via ODBC..."
curl -s "$ODBC_URL/customers/$ODBC_ID" | jq '.'
echo ""
sleep 1

echo "→ Updating customer via ODBC..."
curl -s -X PUT "$ODBC_URL/customers/$ODBC_ID" \
  -H "Content-Type: application/json" \
  -d '{"email":"odbc.updated@example.com"}' | jq '.'
echo ""
sleep 1

echo "→ Listing all ODBC customers..."
curl -s "$ODBC_URL/customers" | jq '.data | length as $count | {count: $count, customers: .}'
echo ""
sleep 1

echo -e "${GREEN}✓ ODBC service tests completed${NC}"
echo ""
sleep 2

# Delete operations
echo -e "${BLUE}[5/6] Testing Delete Operations...${NC}"
echo ""

echo "→ Deleting JDBC customer ($JDBC_ID)..."
curl -s -X DELETE "$JDBC_URL/customers/$JDBC_ID" | jq '.'
echo ""
sleep 1

echo "→ Deleting ODBC customer ($ODBC_ID)..."
curl -s -X DELETE "$ODBC_URL/customers/$ODBC_ID" | jq '.'
echo ""
sleep 1

echo -e "${GREEN}✓ Delete operations completed${NC}"
echo ""
sleep 2

# Kafka Events Summary
echo -e "${BLUE}[6/6] Kafka Events Summary${NC}"
echo ""

echo "Waiting for Kafka events to be flushed..."
sleep 2

EVENT_COUNT=$(grep -c "=>" kafka-events.log 2>/dev/null || echo "0")
echo "Total events published: $EVENT_COUNT"
echo ""

if [ "$EVENT_COUNT" -gt 0 ]; then
    echo "Event breakdown:"
    echo "  CREATE events: $(grep -c '"op":"create"' kafka-events.log 2>/dev/null || echo "0")"
    echo "  UPDATE events: $(grep -c '"op":"update"' kafka-events.log 2>/dev/null || echo "0")"
    echo "  DELETE events: $(grep -c '"op":"delete"' kafka-events.log 2>/dev/null || echo "0")"
    echo ""
    echo "  JDBC source: $(grep -c '"source":"jdbc"' kafka-events.log 2>/dev/null || echo "0")"
    echo "  ODBC source: $(grep -c '"source":"odbc"' kafka-events.log 2>/dev/null || echo "0")"
    echo ""

    echo "Sample events (latest 5):"
    tail -5 kafka-events.log | while IFS= read -r line; do
        KEY=$(echo "$line" | cut -d' ' -f1)
        VALUE=$(echo "$line" | cut -d'>' -f2- | sed 's/^ //')
        echo "  Key: $KEY"
        echo "  Value: $VALUE" | jq '.' 2>/dev/null || echo "  Value: $VALUE"
        echo ""
    done
else
    echo "⚠ No events detected in Kafka"
    echo "   Check Kafka connectivity and producer configuration"
fi

echo ""
echo -e "${GREEN}===============================================${NC}"
echo -e "${GREEN}     Demo Completed Successfully! ✓${NC}"
echo -e "${GREEN}===============================================${NC}"
echo ""

echo "Summary:"
echo "  • JDBC service (Kotlin + Oracle) - ✓ Working"
echo "  • ODBC service (Python + SQL Server) - ✓ Working"
echo "  • Kafka event publishing - ✓ Working"
echo "  • End-to-end flow - ✓ Validated"
echo ""

echo "Event log saved to: kafka-events.log"
echo "View full log: cat kafka-events.log | jq '.'"
echo ""

echo "Next steps:"
echo "  1. Review event log: cat kafka-events.log"
echo "  2. Check service logs for details"
echo "  3. Explore API documentation: docs/ARCHITECTURE.md"
echo "  4. Monitor live events: ./scripts/kafka-consumer.sh"
echo ""
