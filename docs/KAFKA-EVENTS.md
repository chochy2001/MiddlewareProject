# Kafka Events Documentation

This document describes the event schema and usage for the `crud-events` Kafka topic used in the CRUD JDBC/ODBC middleware system.

## Topic Configuration

**Topic Name**: `crud-events`

**Kafka Settings**:
- **Partitions**: 3
- **Replication Factor**: 1
- **Retention**: 7 days (604800000 ms)
- **Segment**: 1 day (86400000 ms)

**Bootstrap Servers**: `localhost:9092`

## Event Schema

All events published to the `crud-events` topic follow this JSON schema:

```json
{
  "$schema": "http://json-schema.org/draft-07/schema#",
  "type": "object",
  "required": ["source", "op", "entity", "id", "timestamp"],
  "properties": {
    "source": {
      "type": "string",
      "enum": ["jdbc", "odbc"],
      "description": "Service that generated the event"
    },
    "op": {
      "type": "string",
      "enum": ["create", "update", "delete"],
      "description": "Operation type"
    },
    "entity": {
      "type": "string",
      "const": "customers",
      "description": "Entity type affected"
    },
    "id": {
      "type": "integer",
      "minimum": 1,
      "description": "Customer ID"
    },
    "payload": {
      "description": "Customer data (null for delete)",
      "oneOf": [
        {
          "type": "object",
          "required": ["name", "email"],
          "properties": {
            "name": {
              "type": "string",
              "minLength": 1,
              "maxLength": 100
            },
            "email": {
              "type": "string",
              "format": "email",
              "minLength": 1,
              "maxLength": 120
            }
          }
        },
        {"type": "null"}
      ]
    },
    "timestamp": {
      "type": "string",
      "format": "date-time",
      "description": "ISO-8601 UTC timestamp"
    }
  }
}
```

Full schema available at: `../specs/001-crud-jdbc-odbc/contracts/kafka-events.schema.json`

## Message Key Format

**Format**: `customers:{id}`

**Examples**:
- `customers:1`
- `customers:42`
- `customers:123`

**Purpose**: Ensures all events for the same customer go to the same partition, maintaining order.

## Event Types

### 1. CREATE Event

Published when a new customer is created.

**Example (JDBC)**:
```json
{
  "source": "jdbc",
  "op": "create",
  "entity": "customers",
  "id": 1,
  "payload": {
    "name": "Alice Johnson",
    "email": "alice@example.com"
  },
  "timestamp": "2025-10-08T15:30:45.123Z"
}
```

**Kafka Message**:
```
Key: customers:1
Value: {JSON payload above}
```

### 2. UPDATE Event

Published when a customer is updated.

**Example (ODBC)**:
```json
{
  "source": "odbc",
  "op": "update",
  "entity": "customers",
  "id": 2,
  "payload": {
    "name": "Bob Smith Updated",
    "email": "bob.smith@example.com"
  },
  "timestamp": "2025-10-08T15:31:20.456Z"
}
```

**Notes**:
- Payload contains the complete customer data after update
- Even partial updates send full customer state

### 3. DELETE Event

Published when a customer is deleted.

**Example (JDBC)**:
```json
{
  "source": "jdbc",
  "op": "delete",
  "entity": "customers",
  "id": 3,
  "payload": null,
  "timestamp": "2025-10-08T15:32:10.789Z"
}
```

**Notes**:
- Payload is always `null` for delete operations
- Timestamp indicates when deletion occurred

## Event Flow

### JDBC Service Event Flow

```
1. HTTP Request → POST /jdbc/customers
   ↓
2. CustomerService.createCustomer()
   • Validate input
   • CustomerDao.create() → Oracle INSERT
   ↓
3. KafkaEventService.publishEvent()
   • Create event JSON
   • Set key: customers:{id}
   • Send to crud-events topic
   ↓
4. Kafka Producer
   • Acks: all (wait for broker confirmation)
   • Compression: snappy
   • Idempotence: enabled
   ↓
5. Event persisted in Kafka
   • Partition determined by key hash
   • Available for consumers
```

### ODBC Service Event Flow

```
1. HTTP Request → POST /odbc/customers
   ↓
2. CustomerService (Python)
   • Pydantic validation
   • ODBC INSERT → SQL Server
   ↓
3. KafkaService.publish_event()
   • Build event dict
   • JSON serialize
   • Set key: customers:{id}
   ↓
4. Kafka Producer (confluent-kafka)
   • Acks: all
   • Delivery callback for confirmation
   ↓
5. Event persisted in Kafka
   • Same partition as JDBC for same ID
   • Maintains event ordering per customer
```

## Consumer Examples

### Console Consumer (Monitoring)

```bash
# Start consumer
./scripts/kafka-consumer.sh

# Or manually
docker exec -it middleware-kafka kafka-console-consumer \
  --bootstrap-server localhost:9092 \
  --topic crud-events \
  --from-beginning \
  --property print.key=true \
  --property key.separator=" => "
```

**Output**:
```
customers:1 => {"source":"jdbc","op":"create","entity":"customers","id":1,"payload":{"name":"Alice Johnson","email":"alice@example.com"},"timestamp":"2025-10-08T15:30:45.123Z"}
customers:2 => {"source":"odbc","op":"create","entity":"customers","id":2,"payload":{"name":"Bob Smith","email":"bob@example.com"},"timestamp":"2025-10-08T15:30:50.789Z"}
customers:1 => {"source":"jdbc","op":"update","entity":"customers","id":1,"payload":{"name":"Alice J. Johnson","email":"alice.johnson@example.com"},"timestamp":"2025-10-08T15:31:15.234Z"}
customers:2 => {"source":"odbc","op":"delete","entity":"customers","id":2,"payload":null,"timestamp":"2025-10-08T15:32:00.567Z"}
```

### Python Consumer

```python
from confluent_kafka import Consumer, KafkaError
import json

config = {
    'bootstrap.servers': 'localhost:9092',
    'group.id': 'crud-events-consumer',
    'auto.offset.reset': 'earliest'
}

consumer = Consumer(config)
consumer.subscribe(['crud-events'])

try:
    while True:
        msg = consumer.poll(1.0)
        if msg is None:
            continue
        if msg.error():
            print(f"Error: {msg.error()}")
            continue

        key = msg.key().decode('utf-8')
        value = json.loads(msg.value().decode('utf-8'))

        print(f"Key: {key}")
        print(f"Source: {value['source']}")
        print(f"Operation: {value['op']}")
        print(f"Customer ID: {value['id']}")
        print(f"Payload: {value['payload']}")
        print(f"Timestamp: {value['timestamp']}")
        print("---")

except KeyboardInterrupt:
    pass
finally:
    consumer.close()
```

### Java Consumer (Kotlin)

```kotlin
import org.apache.kafka.clients.consumer.KafkaConsumer
import kotlinx.serialization.json.Json
import java.time.Duration
import java.util.Properties

val props = Properties().apply {
    put("bootstrap.servers", "localhost:9092")
    put("group.id", "crud-events-consumer")
    put("key.deserializer", "org.apache.kafka.common.serialization.StringDeserializer")
    put("value.deserializer", "org.apache.kafka.common.serialization.StringDeserializer")
    put("auto.offset.reset", "earliest")
}

val consumer = KafkaConsumer<String, String>(props)
consumer.subscribe(listOf("crud-events"))

try {
    while (true) {
        val records = consumer.poll(Duration.ofMillis(1000))
        records.forEach { record ->
            println("Key: ${record.key()}")
            val event = Json.decodeFromString<KafkaEvent>(record.value())
            println("Source: ${event.source}")
            println("Operation: ${event.op}")
            println("Customer ID: ${event.id}")
            println("Payload: ${event.payload}")
            println("Timestamp: ${event.timestamp}")
            println("---")
        }
    }
} finally {
    consumer.close()
}
```

## Event Partitioning

Events are partitioned by customer ID to ensure:
1. All events for a customer go to the same partition
2. Events for the same customer maintain strict ordering
3. Different customers can be processed in parallel

**Partition Assignment**:
```
Key: customers:1  → hash % 3 → Partition 0
Key: customers:2  → hash % 3 → Partition 1
Key: customers:3  → hash % 3 → Partition 2
Key: customers:4  → hash % 3 → Partition 0
...
```

## Event Guarantees

**Delivery Semantics**:
- **At-least-once delivery**: Events guaranteed to be delivered
- **Idempotence enabled**: Duplicate events prevented at producer level
- **Acks=all**: All replicas must acknowledge before considering sent

**Ordering Guarantees**:
- Events for same customer ID are strictly ordered
- Events across different customer IDs may be out of order
- Within a partition, events maintain insertion order

**Reliability Settings**:
```properties
# JDBC Service (Kotlin)
acks=all
retries=3
enable.idempotence=true
max.in.flight.requests.per.connection=5

# ODBC Service (Python)
acks=all
retries=3
enable.idempotence=true
```

## Monitoring Events

### Real-time Monitoring

```bash
# Console consumer with formatting
./scripts/kafka-consumer.sh | jq '.'
```

### Event Count by Operation

```bash
docker exec middleware-kafka kafka-console-consumer \
  --bootstrap-server localhost:9092 \
  --topic crud-events \
  --from-beginning \
  --timeout-ms 5000 \
  2>/dev/null | \
  jq -r '.op' | \
  sort | uniq -c
```

**Output**:
```
  42 create
  18 update
   7 delete
```

### Event Count by Source

```bash
docker exec middleware-kafka kafka-console-consumer \
  --bootstrap-server localhost:9092 \
  --topic crud-events \
  --from-beginning \
  --timeout-ms 5000 \
  2>/dev/null | \
  jq -r '.source' | \
  sort | uniq -c
```

**Output**:
```
  35 jdbc
  32 odbc
```

## Event Validation

### Schema Validation Script

```python
import json
from jsonschema import validate, ValidationError

# Load schema
with open('../specs/001-crud-jdbc-odbc/contracts/kafka-events.schema.json') as f:
    schema = json.load(f)

# Validate event
event = {
    "source": "jdbc",
    "op": "create",
    "entity": "customers",
    "id": 1,
    "payload": {
        "name": "Test User",
        "email": "test@example.com"
    },
    "timestamp": "2025-10-08T15:30:45.123Z"
}

try:
    validate(instance=event, schema=schema)
    print("✓ Event is valid")
except ValidationError as e:
    print(f"✗ Validation error: {e.message}")
```

## Common Use Cases

### Audit Trail

Consume events to build audit log:
```sql
CREATE TABLE audit_log (
    id SERIAL PRIMARY KEY,
    source VARCHAR(10),
    operation VARCHAR(10),
    entity_type VARCHAR(50),
    entity_id INTEGER,
    data JSONB,
    event_timestamp TIMESTAMP,
    recorded_at TIMESTAMP DEFAULT NOW()
);
```

### Data Synchronization

Sync customer data to another system:
```python
def handle_event(event):
    if event['op'] == 'create':
        external_api.create_customer(event['payload'])
    elif event['op'] == 'update':
        external_api.update_customer(event['id'], event['payload'])
    elif event['op'] == 'delete':
        external_api.delete_customer(event['id'])
```

### Analytics

Process events for real-time analytics:
```sql
SELECT
    DATE_TRUNC('hour', event_timestamp) as hour,
    source,
    operation,
    COUNT(*) as event_count
FROM audit_log
GROUP BY 1, 2, 3
ORDER BY 1 DESC;
```

## Troubleshooting

### No Events Appearing

1. **Check topic exists**:
```bash
docker exec middleware-kafka kafka-topics --bootstrap-server localhost:9092 --list
```

2. **Verify producer connectivity**:
- Check service logs for Kafka errors
- Ensure `KAFKA_BOOTSTRAP=localhost:9092` in `.env`

3. **Test with console producer**:
```bash
docker exec -it middleware-kafka kafka-console-producer \
  --bootstrap-server localhost:9092 \
  --topic crud-events \
  --property "parse.key=true" \
  --property "key.separator=:"
```

### Events Out of Order

- Check partition assignment
- Verify same customer ID uses same key
- Increase `max.in.flight.requests.per.connection` to 1 (impacts performance)

### Duplicate Events

- Verify idempotence is enabled
- Check consumer group commits
- Implement deduplication in consumer logic

## Best Practices

1. **Always set message keys** for related events
2. **Use ISO-8601 timestamps** for consistency
3. **Include source identifier** to track event origin
4. **Validate event schema** before processing
5. **Implement error handling** in consumers
6. **Monitor consumer lag** to avoid backlogs
7. **Set appropriate retention** based on replay needs

## References

- [Kafka Documentation](https://kafka.apache.org/documentation/)
- Event Schema: `specs/001-crud-jdbc-odbc/contracts/kafka-events.schema.json` (not included in this repository)
- [Architecture Overview](ARCHITECTURE.md)
- [Troubleshooting Guide](TROUBLESHOOTING.md)
