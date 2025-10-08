<!--
SYNC IMPACT REPORT
==================
Version: 0.0.0 → 1.0.0
Rationale: Initial constitution creation for new project

Added Sections:
- Core Principles (7 principles)
- Technology Stack Standards
- Development Workflow
- Governance

Principles Added:
1. Academic Demonstration Priority
2. Simplicity & Reproducibility
3. Clean Separation of Concerns (JDBC vs ODBC)
4. Middleware Event-Driven Architecture
5. Environment-Based Configuration
6. Comprehensive Documentation
7. Independent Service Verification

Templates Status:
✅ plan-template.md - Aligned with constitution
✅ spec-template.md - Aligned with constitution
✅ tasks-template.md - Aligned with constitution

Follow-up TODOs: None
-->

# CRUD JDBC/ODBC + Middleware Project Constitution

## Core Principles

### I. Academic Demonstration Priority

This project is designed for academic evaluation in **Administrador de Servicios de Internet**. Every architectural decision MUST prioritize clarity of demonstration over production-grade complexity. The professor needs to see:

- Clear evidence of Tomcat installation and deployment
- Clear evidence of Kafka middleware installation and event flow
- Working JDBC connection to Oracle with visible logs
- Working ODBC connection to SQL Server with visible logs
- Complete CRUD operations functioning in both services

**Rationale**: Academic context requires visible, verifiable demonstration of concepts over scalable production patterns.

### II. Simplicity & Reproducibility

Code MUST be simple, well-commented, and include step-by-step reproducible instructions. All setup steps MUST be documented with exact commands. Optional Docker Compose configurations are encouraged to enable one-command environment setup.

**Non-negotiable requirements**:
- README with verified, reproducible installation steps
- Clear logs to STDOUT at INFO level showing connection status (host, port, database, success/failure)
- Sensitive credentials MUST use .env files or environment variables (never hardcoded)
- All commands and scripts MUST be tested and documented

**Rationale**: Project success depends on professor's ability to reproduce and verify functionality without troubleshooting complex configurations.

### III. Clean Separation of Concerns (JDBC vs ODBC)

**Service A (JDBC)**: Kotlin-based WAR file deployed to external Tomcat, connecting to Oracle via JDBC using ojdbc driver. Endpoints under `/jdbc/customers`.

**Service B (ODBC)**: Python-based FastAPI service connecting to SQL Server via pyodbc and ODBC DSN. Endpoints under `/odbc/customers`.

**Non-negotiable rules**:
- Each service MUST be independently startable and testable
- Each service MUST log its own database connection details clearly
- No shared code between services (duplication acceptable for clarity)
- JDBC service MUST NOT embed Tomcat (external Tomcat deployment required)
- ODBC service uses Python/pyodbc (due to deprecated JDBC-ODBC bridge in modern Java)

**Rationale**: Clear separation demonstrates understanding of both JDBC and ODBC technologies independently. Python for ODBC avoids deprecated Java bridge complications while maintaining academic clarity.

### IV. Middleware Event-Driven Architecture

Every mutating operation (Create, Update, Delete) in BOTH services MUST publish a standardized event to Kafka topic `crud-events`.

**Event schema**:
```json
{
  "source": "jdbc|odbc",
  "op": "create|update|delete",
  "entity": "customers",
  "id": 123,
  "payload": {"name":"...", "email":"..."},
  "timestamp": "ISO-8601"
}
```

**Non-negotiable requirements**:
- Kafka event publishing is MANDATORY for all CUD operations
- Events MUST be observable via kafka-console-consumer during demo
- Both services MUST use identical event schema
- Read operations do NOT generate events

**Rationale**: Demonstrates middleware concepts through observable event flow, showing how Kafka enables service integration and audit trails.

### V. Environment-Based Configuration

All environment-specific configuration MUST be externalized. No hardcoded connection strings, credentials, or hostnames in source code.

**Required configuration variables**:
- JDBC: Oracle connection URL, username, password
- ODBC: SQL Server DSN name, connection details
- Kafka: Bootstrap servers
- Service ports

**Rationale**: Enables deployment in different environments (professor's machine, Docker, different networks) without code changes.

### VI. Comprehensive Documentation

Documentation is NOT optional. Each deliverable MUST include clear, tested instructions.

**Required documentation**:
- Root README: Complete setup guide from zero to working demo
- Service-specific READMEs: Installation, configuration, testing instructions
- SQL scripts: Table creation for both Oracle and SQL Server (with type differences noted)
- Kafka setup: Topic creation commands and consumer verification steps
- DSN configuration: Step-by-step ODBC DSN setup for Windows and Linux
- Demo script: Sample curl commands demonstrating full CRUD cycle
- Troubleshooting section: Common issues and solutions

**Optional but recommended**:
- Screenshots/captures of working system
- Simple HTML/JSP UI for visual demonstration

**Rationale**: Academic evaluation requires clear documentation. Comprehensive docs ensure professor can verify functionality and understand architectural decisions.

### VII. Independent Service Verification

Each service MUST be independently verifiable without requiring the other service to be running.

**Verification requirements**:
- Service A (JDBC) can start, connect to Oracle, and serve requests independently
- Service B (ODBC) can start, connect to SQL Server, and serve requests independently
- Kafka consumer can show events from either service independently
- Database tables can be queried directly to verify operations
- Each service provides health/status endpoint showing connection state

**Rationale**: Enables incremental development and isolated troubleshooting. Professor can verify each component separately before full integration demo.

## Technology Stack Standards

**Fixed stack requirements** (changes require constitution amendment):

- **Application Server**: Apache Tomcat 10.x (external, not embedded)
- **Middleware**: Apache Kafka 3.x
- **Database 1**: Oracle Database XE with ojdbc11.jar
- **Database 2**: SQL Server Developer/Express with ODBC Driver 18
- **Service A**: Kotlin 1.9+, Gradle, Jakarta Servlets or Ktor (WAR deployment)
- **Service B**: Python 3.11+, FastAPI, pyodbc
- **Kafka Clients**: Official Kafka client (JVM) and kafka-python

**Data entity** (identical schema in both databases):
```sql
customers (
  id INT PRIMARY KEY AUTO-INCREMENT,
  name VARCHAR(100) NOT NULL,
  email VARCHAR(120) UNIQUE NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
)
```

**Endpoint structure** (identical operations in both services):
- POST /customers (create)
- GET /customers (list all)
- GET /customers/{id} (get one)
- PUT /customers/{id} (update)
- DELETE /customers/{id} (delete)

**Response format** (standardized):
```json
{
  "success": true|false,
  "data": {...},
  "error": "message if applicable"
}
```

## Development Workflow

### Phase 1: Infrastructure Setup
1. Install and verify Kafka (create crud-events topic)
2. Install and verify Tomcat
3. Install and configure Oracle XE (create schema, tables)
4. Install and configure SQL Server + ODBC DSN
5. Verify each component independently before integration

### Phase 2: Service Development
1. Service A (JDBC-Kotlin): Build, package WAR, deploy to Tomcat, verify CRUD + Kafka
2. Service B (ODBC-Python): Install dependencies, configure DSN, verify CRUD + Kafka
3. Each service developed and tested independently

### Phase 3: Integration & Verification
1. Run both services simultaneously
2. Verify CRUD operations in both
3. Verify Kafka events from both sources
4. Run demo script with sample data
5. Document any issues and solutions

### Phase 4: Documentation & Delivery
1. Complete all README files with tested instructions
2. Capture screenshots/evidence of working system
3. Prepare demo presentation materials
4. Package deliverables (source code, WAR, SQL scripts, docker-compose)

### Quality Gates
- **Before Service A completion**: WAR deploys to Tomcat, connects to Oracle, all endpoints respond correctly, Kafka events published
- **Before Service B completion**: Service starts, connects via ODBC DSN, all endpoints respond correctly, Kafka events published
- **Before final delivery**: Both services run simultaneously, demo script executes successfully, all documentation tested by fresh reader

## Governance

**Amendment procedure**:
- Constitution changes require explicit justification tied to project requirements or professor feedback
- Version bumps follow semantic versioning (MAJOR.MINOR.PATCH)
- All dependent templates (.specify/templates/) MUST be reviewed and updated when principles change

**Compliance verification**:
- Each implementation plan (plan.md) MUST include Constitution Check section
- Any violations of simplicity, separation, or documentation principles MUST be explicitly justified
- Pre-delivery checklist MUST verify all seven core principles satisfied

**Complexity justification required for**:
- Additional services beyond Service A and Service B
- Additional middleware beyond Kafka
- Additional databases beyond Oracle and SQL Server
- Frameworks or libraries not listed in Technology Stack Standards

**Version**: 1.0.0 | **Ratified**: 2025-10-08 | **Last Amended**: 2025-10-08
