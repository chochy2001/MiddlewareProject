#!/bin/bash
# Kafka Console Consumer for crud-events topic

KAFKA_CONTAINER="middleware-kafka"
TOPIC_NAME="crud-events"

echo "=== Kafka Console Consumer ==="
echo "Topic: $TOPIC_NAME"
echo "Container: $KAFKA_CONTAINER"
echo ""
echo "Listening for events... (Press Ctrl+C to stop)"
echo ""

docker exec -it $KAFKA_CONTAINER kafka-console-consumer \
  --bootstrap-server localhost:9092 \
  --topic $TOPIC_NAME \
  --from-beginning \
  --property print.key=true \
  --property key.separator=" => "
