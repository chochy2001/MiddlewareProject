# ODBC SQL Server API

FastAPI-based CRUD API service using SQL Server ODBC driver with Kafka event integration.

## Features

- **FastAPI Framework**: Modern, fast Python web framework
- **SQL Server ODBC**: Direct database connectivity using pyodbc
- **Kafka Integration**: Event publishing for all CRUD operations
- **Async Support**: Asynchronous API endpoints
- **Input Validation**: Pydantic models for request/response validation
- **Health Checks**: Database and Kafka connectivity monitoring
- **Docker Support**: Containerized deployment

## Project Structure

```
odbc-sqlserver-api/
├── app/
│   ├── __init__.py
│   ├── main.py                 # FastAPI application entry point
│   ├── config/
│   │   ├── database.py         # SQL Server ODBC configuration
│   │   └── kafka.py            # Kafka producer configuration
│   ├── models/
│   │   └── customer.py         # Pydantic models
│   ├── routes/
│   │   └── customers.py        # Customer API endpoints
│   └── services/
│       ├── customer_service.py # Database operations
│       └── kafka_service.py    # Event publishing
├── tests/
│   ├── __init__.py
│   └── test_api.py             # API endpoint tests
├── requirements.txt            # Python dependencies
├── Dockerfile                  # Container build configuration
├── .env                        # Environment variables
└── README.md                   # This file
```

## Requirements

- Python 3.11+
- SQL Server (2022 or later)
- ODBC Driver 18 for SQL Server
- Apache Kafka
- Docker (optional, for containerized deployment)

## Installation

### Local Development

1. Install Python dependencies:
```bash
cd odbc-sqlserver-api
pip install -r requirements.txt
```

2. Install ODBC Driver 18 for SQL Server:
   - **macOS**:
     ```bash
     brew tap microsoft/mssql-release https://github.com/Microsoft/homebrew-mssql-release
     brew update
     brew install msodbcsql18 mssql-tools18
     ```
   - **Linux (Debian/Ubuntu)**:
     ```bash
     curl https://packages.microsoft.com/keys/microsoft.asc | sudo apt-key add -
     curl https://packages.microsoft.com/config/ubuntu/$(lsb_release -rs)/prod.list | sudo tee /etc/apt/sources.list.d/mssql-release.list
     sudo apt-get update
     sudo ACCEPT_EULA=Y apt-get install -y msodbcsql18 mssql-tools18
     ```

3. Configure environment variables:
```bash
cp .env.example .env
# Edit .env with your configuration
```

4. Start the application:
```bash
python -m app.main
```

The API will be available at `http://localhost:8081`

### Docker Deployment

Build and run the container:
```bash
docker build -t odbc-sqlserver-api .
docker run -p 8081:8081 --env-file .env odbc-sqlserver-api
```

## Configuration

Environment variables (`.env` file):

```bash
# Application Configuration
APP_NAME=ODBC SQL Server API
APP_VERSION=1.0.0
APP_PORT=8081

# SQL Server Configuration
SQLSERVER_HOST=localhost
SQLSERVER_PORT=1433
SQLSERVER_DATABASE=CrudDB
SQLSERVER_USER=crud_user
SQLSERVER_PASSWORD=CrudPass123!
SQLSERVER_DRIVER=ODBC Driver 18 for SQL Server
SQLSERVER_TRUST_CERT=yes

# Kafka Configuration
KAFKA_BOOTSTRAP_SERVERS=localhost:9092
KAFKA_TOPIC=crud-events

# Logging
LOG_LEVEL=INFO
```

## API Endpoints

### Health Check

- **GET** `/health` - Check service health
  ```bash
  curl http://localhost:8081/health
  ```

### Customer Operations

- **GET** `/odbc/customers` - Get all customers
  ```bash
  curl http://localhost:8081/odbc/customers
  ```

- **GET** `/odbc/customers/{id}` - Get customer by ID
  ```bash
  curl http://localhost:8081/odbc/customers/1
  ```

- **POST** `/odbc/customers` - Create new customer
  ```bash
  curl -X POST http://localhost:8081/odbc/customers \
    -H "Content-Type: application/json" \
    -d '{"name": "John Doe", "email": "john@example.com"}'
  ```

- **PUT** `/odbc/customers/{id}` - Update customer
  ```bash
  curl -X PUT http://localhost:8081/odbc/customers/1 \
    -H "Content-Type: application/json" \
    -d '{"name": "John Updated", "email": "john.updated@example.com"}'
  ```

- **DELETE** `/odbc/customers/{id}` - Delete customer
  ```bash
  curl -X DELETE http://localhost:8081/odbc/customers/1
  ```

## Testing

Run unit tests:
```bash
pytest tests/ -v
```

Run with coverage:
```bash
pytest tests/ --cov=app --cov-report=html
```

## Kafka Events

All CRUD operations publish events to the configured Kafka topic with the following structure:

```json
{
  "event_type": "CREATE|UPDATE|DELETE",
  "customer_id": 123,
  "customer_data": {
    "id": 123,
    "name": "John Doe",
    "email": "john@example.com",
    "created_at": "2025-10-08T12:00:00"
  },
  "timestamp": "2025-10-08T12:00:00",
  "source": "odbc-service"
}
```

## Database Schema

```sql
CREATE TABLE dbo.customers (
    id INT IDENTITY(1,1) PRIMARY KEY,
    name NVARCHAR(100) NOT NULL,
    email NVARCHAR(120) NOT NULL UNIQUE,
    created_at DATETIME2 DEFAULT GETUTCDATE() NOT NULL
);
```

## Development

### Code Style

- Follow PEP 8 guidelines
- Use type hints
- Document functions with docstrings
- Keep functions focused and testable

### Adding New Endpoints

1. Define Pydantic models in `app/models/`
2. Create service functions in `app/services/`
3. Add routes in `app/routes/`
4. Include router in `app/main.py`
5. Write tests in `tests/`

## Troubleshooting

### ODBC Driver Not Found

If you get "Data source name not found and no default driver specified":
1. Verify ODBC driver installation: `odbcinst -q -d`
2. Check driver name matches `.env` configuration
3. On macOS, may need to link drivers: `brew link --force msodbcsql18`

### Database Connection Failed

1. Verify SQL Server is running
2. Check connection string in `.env`
3. Ensure user has proper permissions
4. Test connection: `docker exec middleware-sqlserver /opt/mssql-tools/bin/sqlcmd -S localhost -U crud_user -P CrudPass123!`

### Kafka Connection Failed

1. Verify Kafka is running: `docker ps | grep kafka`
2. Check bootstrap servers configuration
3. Test topic exists: `docker exec middleware-kafka kafka-topics --list --bootstrap-server localhost:9092`

## License

Part of the Middleware Project - Academic Use
