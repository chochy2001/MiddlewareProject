#!/bin/bash
# Kafka Topic Initialization Script
# Creates the crud-events topic with 3 partitions for the middleware demo

set -e

KAFKA_CONTAINER="middleware-kafka"
TOPIC_NAME="crud-events"
PARTITIONS=3
REPLICATION_FACTOR=1

echo "Waiting for Kafka to be ready..."
until docker exec $KAFKA_CONTAINER kafka-broker-api-versions --bootstrap-server localhost:9092 > /dev/null 2>&1; do
  echo "Kafka is not ready yet. Waiting..."
  sleep 5
done

echo "Kafka is ready. Creating topic '$TOPIC_NAME'..."

# Check if topic already exists
if docker exec $KAFKA_CONTAINER kafka-topics --bootstrap-server localhost:9092 --list | grep -q "^${TOPIC_NAME}$"; then
  echo "Topic '$TOPIC_NAME' already exists. Skipping creation."
else
  docker exec $KAFKA_CONTAINER kafka-topics \
    --bootstrap-server localhost:9092 \
    --create \
    --topic $TOPIC_NAME \
    --partitions $PARTITIONS \
    --replication-factor $REPLICATION_FACTOR \
    --config retention.ms=604800000 \
    --config segment.ms=86400000

  echo "Topic '$TOPIC_NAME' created successfully with $PARTITIONS partitions."
fi

# Describe the topic to verify
echo ""
echo "Topic details:"
docker exec $KAFKA_CONTAINER kafka-topics \
  --bootstrap-server localhost:9092 \
  --describe \
  --topic $TOPIC_NAME

echo ""
echo "Kafka topic initialization complete!"
