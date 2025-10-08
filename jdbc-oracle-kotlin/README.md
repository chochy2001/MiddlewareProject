# JDBC Oracle Kotlin Service

Kotlin-based customer management service using JDBC connectivity to Oracle XE 21c, deployed as WAR to Apache Tomcat.

## Technology Stack

- **Language**: Kotlin 1.9.22
- **Framework**: Ktor 2.3.7
- **Database**: Oracle XE 21c (JDBC)
- **Connection Pool**: HikariCP 5.1.0
- **Middleware**: Apache Kafka 3.6.1
- **Deployment**: Apache Tomcat 10.x (WAR)

## Prerequisites

- Java 17+
- Gradle 8.x
- Apache Tomcat 10.x
- Oracle XE 21c (Docker container)
- Apache Kafka 3.x (Docker container)

## Configuration

Copy `.env.example` to `.env` and update with your values:

```bash
cp .env.example .env
```

Default configuration:

```env
ORACLE_URL=jdbc:oracle:thin:@localhost:1521/XEPDB1
ORACLE_USER=crud_user
ORACLE_PASSWORD=crud_pass
KAFKA_BOOTSTRAP=localhost:9092
SERVICE_PORT=8080
```

## Building

Build the WAR file:

```bash
./gradlew clean build war
```

The WAR file will be generated at: `build/libs/jdbc-oracle-service.war`

## Deployment to Tomcat

### Manual Deployment

1. Build the WAR file (see above)
2. Copy to Tomcat webapps directory:

```bash
cp build/libs/jdbc-oracle-service.war $CATALINA_HOME/webapps/jdbc.war
```

3. Start Tomcat:

```bash
$CATALINA_HOME/bin/catalina.sh run
```

### Using Deployment Script

```bash
../scripts/deploy-jdbc-war.sh
```

## API Endpoints

Base URL: `http://localhost:8080/jdbc`

### Customers Resource

- `GET /customers` - List all customers
- `POST /customers` - Create a new customer
- `GET /customers/{id}` - Get customer by ID
- `PUT /customers/{id}` - Update customer
- `DELETE /customers/{id}` - Delete customer

### Request/Response Examples

**Create Customer**:

```bash
curl -X POST http://localhost:8080/jdbc/customers \
  -H "Content-Type: application/json" \
  -d '{"name":"Alice Johnson","email":"alice@example.com"}'
```

**Response**:

```json
{
  "success": true,
  "data": {
    "id": 1,
    "name": "Alice Johnson",
    "email": "alice@example.com",
    "created_at": "2025-10-08T15:30:45Z"
  }
}
```

**List Customers**:

```bash
curl http://localhost:8080/jdbc/customers
```

**Update Customer**:

```bash
curl -X PUT http://localhost:8080/jdbc/customers/1 \
  -H "Content-Type: application/json" \
  -d '{"name":"Alice J. Johnson"}'
```

**Delete Customer**:

```bash
curl -X DELETE http://localhost:8080/jdbc/customers/1
```

## Kafka Event Publishing

All CRUD operations (create, update, delete) publish events to Kafka topic `crud-events`.

**Event Schema**:

```json
{
  "source": "jdbc",
  "op": "create|update|delete",
  "entity": "customers",
  "id": 1,
  "payload": {
    "name": "Alice Johnson",
    "email": "alice@example.com"
  },
  "timestamp": "2025-10-08T15:30:45.123Z"
}
```

## Testing

Run the demo script to test all endpoints:

```bash
cd ..
./scripts/demo-crud-jdbc.sh
```

Monitor Kafka events:

```bash
./scripts/kafka-consumer.sh
```

## Project Structure

```
jdbc-oracle-kotlin/
├── build.gradle.kts           # Gradle build configuration
├── settings.gradle.kts         # Gradle settings
├── gradle.properties           # Dependency versions
├── .env.example               # Environment variables template
└── src/
    └── main/
        ├── kotlin/com/academic/jdbc/
        │   ├── Application.kt          # Ktor application entry point
        │   ├── config/
        │   │   ├── DatabaseConfig.kt   # HikariCP connection pool
        │   │   └── KafkaConfig.kt      # Kafka producer setup
        │   ├── model/
        │   │   └── Customer.kt         # Customer data class
        │   ├── dao/
        │   │   └── CustomerDao.kt      # JDBC data access
        │   ├── service/
        │   │   ├── CustomerService.kt  # Business logic
        │   │   └── KafkaEventService.kt # Event publishing
        │   └── routes/
        │       └── CustomerRoutes.kt   # API endpoints
        ├── resources/
        │   └── logback.xml            # Logging configuration
        └── webapp/
            └── WEB-INF/
                └── web.xml            # WAR deployment descriptor
```

## Troubleshooting

### Build fails with "Could not resolve dependency"

Ensure you have internet connection and Maven Central is accessible.

### Tomcat deployment fails

Check Tomcat logs:

```bash
tail -f $CATALINA_HOME/logs/catalina.out
```

### Database connection error

Verify Oracle container is running:

```bash
docker ps | grep middleware-oracle
```

Test database connectivity:

```bash
docker exec -it middleware-oracle sqlplus crud_user/crud_pass@XEPDB1
```

### Kafka connection error

Ensure Kafka container is running and topic exists:

```bash
docker ps | grep middleware-kafka
./deploy/kafka/kafka-init.sh
```

## Development

For local development without Tomcat:

```bash
./gradlew run
```

This will start the service on port 8080.

## Logging

Logs are configured in `src/main/resources/logback.xml`.

Default log level: INFO

View Tomcat application logs:

```bash
tail -f $CATALINA_HOME/logs/jdbc-oracle-service.log
```

## API Documentation

See OpenAPI specification: `../specs/001-crud-jdbc-odbc/contracts/jdbc-api.yaml`
