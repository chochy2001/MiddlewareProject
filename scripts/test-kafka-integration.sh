#!/bin/bash

# Kafka Integration End-to-End Test
# Verifies that CRUD operations publish events correctly to Kafka

set -e

JDBC_BASE_URL="http://localhost:8080"

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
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

print_header() {
    echo -e "${BLUE}========================================="
    echo -e "$1"
    echo -e "=========================================${NC}"
}

# Function to consume Kafka events
consume_kafka_events() {
    print_info "Consuming Kafka events for 5 seconds..."
    timeout 5 docker exec middleware-kafka kafka-console-consumer \
        --bootstrap-server localhost:9092 \
        --topic crud-events \
        --from-beginning \
        --property print.key=true \
        --property key.separator=":" 2>/dev/null || true
}

print_header "Kafka Integration End-to-End Test"
echo ""

# 1. Verify infrastructure
print_info "Step 1: Verifying infrastructure..."

if ! docker ps --filter "name=middleware-kafka" --format "{{.Names}}" | grep -q middleware-kafka; then
    print_error "Kafka is not running"
    exit 1
fi
print_success "Kafka is running"

if ! docker ps --filter "name=middleware-oracle" --format "{{.Names}}" | grep -q middleware-oracle; then
    print_error "Oracle is not running"
    exit 1
fi
print_success "Oracle is running"

if ! curl -s "${JDBC_BASE_URL}/health" | grep -q "healthy"; then
    print_error "JDBC service is not healthy"
    exit 1
fi
print_success "JDBC service is healthy"

echo ""

# 2. Clear existing Kafka events (read and discard)
print_info "Step 2: Clearing existing Kafka events..."
timeout 2 docker exec middleware-kafka kafka-console-consumer \
    --bootstrap-server localhost:9092 \
    --topic crud-events \
    --from-beginning \
    --timeout-ms 1000 2>/dev/null >/dev/null || true
print_success "Kafka topic prepared"

echo ""

# 3. Create a customer
print_info "Step 3: Creating customer..."
CREATE_RESPONSE=$(curl -s -X POST "${JDBC_BASE_URL}/jdbc/customers" \
    -H "Content-Type: application/json" \
    -d '{
        "name": "Kafka Test User",
        "email": "kafka.test@integration.com"
    }')

CUSTOMER_ID=$(echo "$CREATE_RESPONSE" | grep -o '"id":[0-9]*' | grep -o '[0-9]*')
if [ -z "$CUSTOMER_ID" ]; then
    print_error "Failed to create customer"
    echo "$CREATE_RESPONSE"
    exit 1
fi
print_success "Customer created with ID: $CUSTOMER_ID"

# Wait for Kafka event propagation
sleep 2

echo ""

# 4. Verify CREATE event
print_info "Step 4: Verifying CREATE event in Kafka..."
CREATE_EVENT=$(timeout 5 docker exec middleware-kafka kafka-console-consumer \
    --bootstrap-server localhost:9092 \
    --topic crud-events \
    --from-beginning \
    --max-messages 100 \
    --timeout-ms 3000 2>/dev/null | \
    grep -i "CREATE" | \
    grep "$CUSTOMER_ID" || true)

if [ -z "$CREATE_EVENT" ]; then
    print_error "CREATE event not found in Kafka"
    print_info "Events found:"
    consume_kafka_events
    exit 1
fi
print_success "CREATE event found:"
echo "$CREATE_EVENT" | head -1

echo ""

# 5. Update the customer
print_info "Step 5: Updating customer..."
UPDATE_RESPONSE=$(curl -s -X PUT "${JDBC_BASE_URL}/jdbc/customers/${CUSTOMER_ID}" \
    -H "Content-Type: application/json" \
    -d '{
        "name": "Kafka Test User Updated",
        "email": "kafka.updated@integration.com"
    }')

if ! echo "$UPDATE_RESPONSE" | grep -q "Updated"; then
    print_error "Failed to update customer"
    exit 1
fi
print_success "Customer updated"

# Wait for Kafka event propagation
sleep 2

echo ""

# 6. Verify UPDATE event
print_info "Step 6: Verifying UPDATE event in Kafka..."
UPDATE_EVENT=$(timeout 5 docker exec middleware-kafka kafka-console-consumer \
    --bootstrap-server localhost:9092 \
    --topic crud-events \
    --from-beginning \
    --max-messages 100 \
    --timeout-ms 3000 2>/dev/null | \
    grep -i "UPDATE" | \
    grep "$CUSTOMER_ID" || true)

if [ -z "$UPDATE_EVENT" ]; then
    print_error "UPDATE event not found in Kafka"
    print_info "Events found:"
    consume_kafka_events
    exit 1
fi
print_success "UPDATE event found:"
echo "$UPDATE_EVENT" | head -1

echo ""

# 7. Delete the customer
print_info "Step 7: Deleting customer..."
DELETE_RESPONSE=$(curl -s -X DELETE "${JDBC_BASE_URL}/jdbc/customers/${CUSTOMER_ID}" -w "\nHTTP_STATUS:%{http_code}")
HTTP_STATUS=$(echo "$DELETE_RESPONSE" | grep "HTTP_STATUS" | cut -d: -f2)

if [ "$HTTP_STATUS" != "204" ]; then
    print_error "Failed to delete customer (HTTP $HTTP_STATUS)"
    exit 1
fi
print_success "Customer deleted"

# Wait for Kafka event propagation
sleep 2

echo ""

# 8. Verify DELETE event
print_info "Step 8: Verifying DELETE event in Kafka..."
DELETE_EVENT=$(timeout 5 docker exec middleware-kafka kafka-console-consumer \
    --bootstrap-server localhost:9092 \
    --topic crud-events \
    --from-beginning \
    --max-messages 100 \
    --timeout-ms 3000 2>/dev/null | \
    grep -i "DELETE" | \
    grep "$CUSTOMER_ID" || true)

if [ -z "$DELETE_EVENT" ]; then
    print_error "DELETE event not found in Kafka"
    print_info "Events found:"
    consume_kafka_events
    exit 1
fi
print_success "DELETE event found:"
echo "$DELETE_EVENT" | head -1

echo ""
echo ""

# 9. Summary
print_header "Integration Test Summary"
echo ""
print_success "All Kafka events verified successfully!"
echo ""
print_info "Events Verified:"
echo "  ✓ CREATE event for customer ID $CUSTOMER_ID"
echo "  ✓ UPDATE event for customer ID $CUSTOMER_ID"
echo "  ✓ DELETE event for customer ID $CUSTOMER_ID"
echo ""
print_info "Kafka Topic: crud-events"
print_info "Service: JDBC (jdbc-service)"
print_info "Database: Oracle XE 21c"
echo ""
print_success "End-to-end Kafka integration: WORKING ✓"
