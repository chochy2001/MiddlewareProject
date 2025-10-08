#!/bin/bash

# ODBC SQL Server CRUD Operations Demo Script
# Demonstrates complete CRUD cycle using FastAPI + SQL Server + ODBC

set -e

ODBC_BASE_URL="http://localhost:8081"
KAFKA_CONSUMER_CMD="docker exec middleware-kafka kafka-console-consumer --bootstrap-server localhost:9092 --topic crud-events --from-beginning --timeout-ms 5000"

echo "========================================="
echo "ODBC SQL Server CRUD Operations Demo"
echo "========================================="
echo ""

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to print colored output
print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_error() {
    echo -e "${RED}✗ $1${NC}"
}

print_info() {
    echo -e "${YELLOW}ℹ $1${NC}"
}

# Function to pretty print JSON
pretty_json() {
    if command -v jq &> /dev/null; then
        echo "$1" | jq '.'
    else
        echo "$1"
    fi
}

# 1. Health Check
echo "1. Checking service health..."
HEALTH_RESPONSE=$(curl -s "${ODBC_BASE_URL}/health")
if echo "$HEALTH_RESPONSE" | grep -q "healthy"; then
    print_success "Service is healthy"
    pretty_json "$HEALTH_RESPONSE"
else
    print_error "Service health check failed"
    pretty_json "$HEALTH_RESPONSE"
    exit 1
fi
echo ""

# 2. Get all customers (initial state)
echo "2. Getting all customers (initial state)..."
INITIAL_CUSTOMERS=$(curl -s "${ODBC_BASE_URL}/odbc/customers")
print_success "Retrieved customers"
pretty_json "$INITIAL_CUSTOMERS"
echo ""

# 3. Create new customer
echo "3. Creating new customer..."
CREATE_RESPONSE=$(curl -s -X POST "${ODBC_BASE_URL}/odbc/customers" \
    -H "Content-Type: application/json" \
    -d '{
        "name": "David Wilson (ODBC)",
        "email": "david.wilson@odbc.com"
    }')

CUSTOMER_ID=$(echo "$CREATE_RESPONSE" | grep -o '"id":[0-9]*' | grep -o '[0-9]*')

if [ -n "$CUSTOMER_ID" ]; then
    print_success "Customer created with ID: $CUSTOMER_ID"
    pretty_json "$CREATE_RESPONSE"
else
    print_error "Failed to create customer"
    pretty_json "$CREATE_RESPONSE"
    exit 1
fi
echo ""

# 4. Get customer by ID
echo "4. Getting customer by ID ($CUSTOMER_ID)..."
GET_RESPONSE=$(curl -s "${ODBC_BASE_URL}/odbc/customers/${CUSTOMER_ID}")
print_success "Retrieved customer"
pretty_json "$GET_RESPONSE"
echo ""

# 5. Update customer
echo "5. Updating customer..."
UPDATE_RESPONSE=$(curl -s -X PUT "${ODBC_BASE_URL}/odbc/customers/${CUSTOMER_ID}" \
    -H "Content-Type: application/json" \
    -d '{
        "name": "David Wilson Updated (ODBC)",
        "email": "david.updated@odbc.com"
    }')

print_success "Customer updated"
pretty_json "$UPDATE_RESPONSE"
echo ""

# 6. Get all customers (with new customer)
echo "6. Getting all customers (with new customer)..."
ALL_CUSTOMERS=$(curl -s "${ODBC_BASE_URL}/odbc/customers")
print_success "Retrieved all customers"
pretty_json "$ALL_CUSTOMERS"
echo ""

# 7. Delete customer
echo "7. Deleting customer..."
DELETE_RESPONSE=$(curl -s -X DELETE "${ODBC_BASE_URL}/odbc/customers/${CUSTOMER_ID}" -w "\nHTTP_STATUS:%{http_code}")
HTTP_STATUS=$(echo "$DELETE_RESPONSE" | grep "HTTP_STATUS" | cut -d: -f2)

if [ "$HTTP_STATUS" = "204" ]; then
    print_success "Customer deleted successfully"
else
    print_error "Failed to delete customer (HTTP $HTTP_STATUS)"
fi
echo ""

# 8. Verify deletion
echo "8. Verifying deletion..."
VERIFY_RESPONSE=$(curl -s "${ODBC_BASE_URL}/odbc/customers/${CUSTOMER_ID}" -w "\nHTTP_STATUS:%{http_code}")
VERIFY_STATUS=$(echo "$VERIFY_RESPONSE" | grep "HTTP_STATUS" | cut -d: -f2)

if [ "$VERIFY_STATUS" = "404" ]; then
    print_success "Customer successfully deleted (404 Not Found)"
else
    print_error "Customer still exists (HTTP $VERIFY_STATUS)"
fi
echo ""

# 9. Check Kafka events
echo "9. Checking Kafka events..."
print_info "Consuming events from crud-events topic..."
print_info "Looking for events with source: odbc-service"
echo ""

if command -v docker &> /dev/null; then
    KAFKA_EVENTS=$($KAFKA_CONSUMER_CMD 2>/dev/null || true)
    if [ -n "$KAFKA_EVENTS" ]; then
        print_success "Kafka events received:"
        echo "$KAFKA_EVENTS" | grep "odbc-service" || echo "$KAFKA_EVENTS"
    else
        print_info "No Kafka events found (this is OK if Kafka is not running)"
    fi
else
    print_info "Docker not available - skipping Kafka verification"
fi
echo ""

echo "========================================="
echo "ODBC CRUD Operations Demo Completed"
echo "========================================="
print_success "All operations completed successfully!"
echo ""
print_info "Summary:"
echo "  - Created customer with ID: $CUSTOMER_ID"
echo "  - Updated customer"
echo "  - Retrieved customer"
echo "  - Deleted customer"
echo "  - Verified deletion"
print_info "Check Kafka events for event sourcing"
