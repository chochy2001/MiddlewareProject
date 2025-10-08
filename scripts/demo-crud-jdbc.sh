#!/bin/bash
# Demo script for JDBC service CRUD operations

set -e

BASE_URL="http://localhost:8080/jdbc"

echo "=== JDBC Service CRUD Demo ==="
echo ""
echo "Base URL: $BASE_URL"
echo ""

# Health check
echo "1. Health Check..."
curl -s "$BASE_URL/health" | jq '.'
echo ""

# Create customer
echo "2. Creating customer (Alice Johnson)..."
RESPONSE=$(curl -s -X POST "$BASE_URL/customers" \
  -H "Content-Type: application/json" \
  -d '{"name":"Alice Johnson","email":"alice@example.com"}')
echo "$RESPONSE" | jq '.'
ALICE_ID=$(echo "$RESPONSE" | jq -r '.data.id')
echo "Created customer ID: $ALICE_ID"
echo ""

# Create another customer
echo "3. Creating customer (Bob Smith)..."
RESPONSE=$(curl -s -X POST "$BASE_URL/customers" \
  -H "Content-Type: application/json" \
  -d '{"name":"Bob Smith","email":"bob@example.com"}')
echo "$RESPONSE" | jq '.'
BOB_ID=$(echo "$RESPONSE" | jq -r '.data.id')
echo "Created customer ID: $BOB_ID"
echo ""

# List all customers
echo "4. Listing all customers..."
curl -s "$BASE_URL/customers" | jq '.'
echo ""

# Get customer by ID
echo "5. Getting customer by ID ($ALICE_ID)..."
curl -s "$BASE_URL/customers/$ALICE_ID" | jq '.'
echo ""

# Update customer
echo "6. Updating customer ($ALICE_ID)..."
curl -s -X PUT "$BASE_URL/customers/$ALICE_ID" \
  -H "Content-Type: application/json" \
  -d '{"name":"Alice J. Johnson","email":"alice.johnson@example.com"}' | jq '.'
echo ""

# Get updated customer
echo "7. Getting updated customer ($ALICE_ID)..."
curl -s "$BASE_URL/customers/$ALICE_ID" | jq '.'
echo ""

# Delete customer
echo "8. Deleting customer ($BOB_ID)..."
curl -s -X DELETE "$BASE_URL/customers/$BOB_ID" | jq '.'
echo ""

# List customers after deletion
echo "9. Listing customers after deletion..."
curl -s "$BASE_URL/customers" | jq '.'
echo ""

# Test validation errors
echo "10. Testing validation (invalid email)..."
curl -s -X POST "$BASE_URL/customers" \
  -H "Content-Type: application/json" \
  -d '{"name":"Test User","email":"invalid-email"}' | jq '.'
echo ""

echo "11. Testing validation (missing name)..."
curl -s -X POST "$BASE_URL/customers" \
  -H "Content-Type: application/json" \
  -d '{"email":"test@example.com"}' | jq '.'
echo ""

echo "12. Testing duplicate email..."
curl -s -X POST "$BASE_URL/customers" \
  -H "Content-Type: application/json" \
  -d '{"name":"Duplicate Test","email":"alice.johnson@example.com"}' | jq '.'
echo ""

echo "=== Demo Complete ==="
echo ""
echo "Check Kafka events with: ./scripts/kafka-consumer.sh"
