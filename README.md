# Sistema de Middleware con Apache Kafka + Integración JDBC/ODBC

**Proyecto Académico:** Administración de Servicios de Internet (ASI)
**Práctica 6:** Implementación de Middleware y Conectividad a Bases de Datos

---

## 📋 Índice

1. [¿Qué es este proyecto?](#qué-es-este-proyecto)
2. [Conceptos fundamentales](#conceptos-fundamentales)
3. [Arquitectura del sistema](#arquitectura-del-sistema)
4. [Requisitos previos](#requisitos-previos)
5. [Parte 1: Instalación del Middleware (Apache Kafka)](#parte-1-instalación-del-middleware-apache-kafka)
6. [Parte 2: Instalación de Servidores de Aplicación](#parte-2-instalación-de-servidores-de-aplicación)
7. [Parte 3: Programación de Servicios](#parte-3-programación-de-servicios)
8. [Parte 4: Conexión a Bases de Datos](#parte-4-conexión-a-bases-de-datos)
9. [Pruebas y verificación](#pruebas-y-verificación)
10. [Documentación adicional](#documentación-adicional)

---

## ¿Qué es este proyecto?

Este proyecto demuestra la implementación de una **arquitectura basada en eventos (Event-Driven Architecture)** utilizando **middleware** para integrar dos servicios independientes que acceden a diferentes bases de datos usando distintas tecnologías de conectividad.

### Componentes principales:

1. **Servicio JDBC** (Java Database Connectivity): Escrito en **Kotlin**, se conecta a una base de datos **Oracle XE** y ejecuta operaciones CRUD (Crear, Leer, Actualizar, Eliminar)
2. **Servicio ODBC** (Open Database Connectivity): Escrito en **Python**, se conecta a **SQL Server** y realiza las mismas operaciones CRUD
3. **Apache Kafka**: Actúa como **middleware** (capa intermedia) que recibe todos los eventos de ambos servicios cuando se crean, actualizan o eliminan registros

### ¿Por qué es importante?

En el mundo real, las empresas tienen múltiples sistemas que necesitan comunicarse entre sí. El middleware permite:
- **Desacoplar** servicios: cada sistema puede funcionar independientemente
- **Escalabilidad**: agregar nuevos consumidores de eventos sin modificar los productores
- **Auditoría**: todos los cambios quedan registrados en Kafka
- **Integración**: diferentes tecnologías (Java, Python, Oracle, SQL Server) trabajando juntas

---

## Conceptos Fundamentales

### 🔄 ¿Qué es Middleware?

**Middleware** es software que actúa como **puente o intermediario** entre diferentes aplicaciones, permitiéndoles comunicarse e intercambiar datos aunque estén escritas en diferentes lenguajes o ejecutándose en diferentes plataformas.

**Analogía**: Piensa en el middleware como un **traductor universal** en una conferencia internacional. Las personas hablan diferentes idiomas (aplicaciones en diferentes tecnologías), pero el traductor (middleware) permite que todas se entiendan.

**Apache Kafka como middleware**:
- **¿Qué es?**: Es una plataforma distribuida de streaming de eventos que funciona como un "log" (registro) donde se publican y consumen mensajes
- **¿Por qué Kafka?**: Es altamente escalable, tolerante a fallos, y permite que múltiples aplicaciones lean los mismos eventos sin interferir entre sí
- **¿Cómo funciona?**: Kafka organiza los eventos en "topics" (temas), similar a carpetas donde se guardan mensajes relacionados

### 🔌 ¿Qué es JDBC?

**JDBC (Java Database Connectivity)** es una **API estándar de Java** que permite a programas Java conectarse y ejecutar consultas en bases de datos relacionales.

**Características**:
- **Específico de Java/JVM**: Solo funciona en aplicaciones que corren en la Máquina Virtual de Java
- **Fuertemente tipado**: Los tipos de datos están bien definidos y verificados en tiempo de compilación
- **Driver nativo**: Cada base de datos (Oracle, MySQL, PostgreSQL) proporciona su propio driver JDBC
- **Alto rendimiento**: Conexión directa y optimizada para la base de datos específica

**¿Por qué usarlo?**:
- Es el estándar de facto para conectividad Java-Base de Datos
- Drivers oficiales optimizados por los fabricantes de bases de datos
- Excelente para aplicaciones empresariales en ecosistema Java

**Ejemplo real**: Si tienes una aplicación bancaria en Java que necesita consultar saldos de Oracle Database, usarías JDBC.

### 🔗 ¿Qué es ODBC?

**ODBC (Open Database Connectivity)** es un **estándar de acceso a bases de datos independiente del lenguaje** que permite conectarse a cualquier base de datos desde cualquier lenguaje de programación.

**Características**:
- **Multiplataforma**: Funciona en Windows, Linux, macOS
- **Independiente del lenguaje**: Puede usarse desde Python, C, C++, PHP, etc.
- **Driver universal**: Un solo driver ODBC puede conectarse a múltiples tipos de bases de datos
- **Capa de abstracción**: Proporciona una interfaz común para diferentes bases de datos

**¿Por qué usarlo?**:
- Flexibilidad para cambiar de base de datos sin reescribir código
- Ideal cuando necesitas conectar aplicaciones no-Java a bases de datos
- Estándar en sistemas legacy y herramientas de reporteo

**Ejemplo real**: Una aplicación Python de análisis de datos que necesita leer de SQL Server, Oracle y PostgreSQL usando el mismo código.

### 🗄️ ¿Por qué Oracle y SQL Server?

**Oracle Database**:
- Base de datos empresarial robusta usada en bancos, telecomunicaciones y gobierno
- Excelente para transacciones complejas y grandes volúmenes
- Elegida para demostrar conectividad JDBC (tecnología Java-Oracle es muy común)

**SQL Server**:
- Base de datos de Microsoft ampliamente usada en empresas con infraestructura Windows
- Integración nativa con herramientas Microsoft (.NET, PowerBI, Excel)
- Elegida para demostrar conectividad ODBC (SQL Server tiene excelente soporte ODBC)

### 🏗️ ¿Qué es una Arquitectura Basada en Eventos?

Es un patrón de diseño donde los componentes del sistema se comunican mediante **eventos** (notificaciones de que algo sucedió) en lugar de llamadas directas.

**Ventajas**:
1. **Desacoplamiento**: El productor del evento no sabe quién lo consume
2. **Escalabilidad**: Múltiples consumidores pueden procesar el mismo evento
3. **Auditoría**: Todos los eventos quedan registrados
4. **Resiliencia**: Si un consumidor falla, puede reprocessar eventos

**En este proyecto**:
- **Evento CREATE**: Se publica cuando se crea un nuevo cliente
- **Evento UPDATE**: Se publica cuando se actualiza un cliente existente
- **Evento DELETE**: Se publica cuando se elimina un cliente

---

## Arquitectura del Sistema

```
┌─────────────────────────────────────────────────────────────────┐
│                        CLIENTES / USUARIOS                      │
└────────────┬────────────────────────────────┬───────────────────┘
             │                                │
             ▼                                ▼
    ┌─────────────────┐              ┌─────────────────┐
    │ Servicio JDBC   │              │ Servicio ODBC   │
    │   (Kotlin)      │              │    (Python)     │
    │   Puerto 8080   │              │   Puerto 8082   │
    └────────┬────────┘              └────────┬────────┘
             │                                │
             │  ┌──────────────────────────┐  │
             └─▶│   Apache Kafka           │◀─┘
                │   (Middleware)           │
                │   Topic: crud-events     │
                │   Puerto 9092            │
                └────┬──────────────┬──────┘
                     │              │
          ┌──────────▼──┐      ┌───▼──────────┐
          │  Oracle XE  │      │ SQL Server   │
          │  (JDBC)     │      │ (ODBC)       │
          │  Puerto 1521│      │ Puerto 1433  │
          └─────────────┘      └──────────────┘
```

**Flujo de operación**:
1. Cliente hace petición HTTP (ej: crear cliente) al servicio JDBC o ODBC
2. El servicio ejecuta la operación en su base de datos (INSERT, UPDATE, DELETE)
3. Si la operación es exitosa, el servicio publica un evento a Kafka
4. Kafka almacena el evento en el topic `crud-events`
5. Cualquier consumidor interesado puede leer estos eventos (analytics, auditoría, sincronización, etc.)

---

## Requisitos Previos

### Software necesario

| Software | Versión | ¿Para qué sirve? |
|----------|---------|------------------|
| **Docker Desktop** | 4.x+ | Ejecutar contenedores con Kafka, Oracle y SQL Server |
| **Java JDK** | 17+ | Compilar y ejecutar el servicio JDBC (Kotlin) |
| **Python** | 3.11+ | Ejecutar el servicio ODBC |
| **Gradle** | 8.x | Sistema de construcción para proyectos Kotlin/Java |
| **Git** | Cualquiera | Control de versiones |

### Recursos del sistema

- **RAM**: 8GB mínimo (16GB recomendado)
- **Disco**: 10GB libres
- **Puertos**: 1433, 1521, 8080, 8082, 9092 deben estar disponibles

### Estructura del proyecto

```
proyectoMiddleware/
│
├── jdbc-oracle-kotlin/          # 📁 Servicio JDBC (Kotlin + Ktor)
│   ├── src/                     # Código fuente
│   ├── build.gradle.kts         # Configuración de construcción
│   └── Dockerfile               # Imagen Docker del servicio
│
├── odbc-sqlserver-api/          # 📁 Servicio ODBC (Python + FastAPI)
│   ├── app/                     # Código fuente
│   │   ├── main.py              # Aplicación principal
│   │   ├── config/              # Configuraciones (DB, Kafka)
│   │   ├── models/              # Modelos de datos
│   │   ├── routes/              # Endpoints REST
│   │   └── services/            # Lógica de negocio
│   ├── requirements.txt         # Dependencias Python
│   ├── .env                     # Variables de entorno
│   └── Dockerfile               # Imagen Docker del servicio
│
├── deploy/                      # 📁 Scripts de infraestructura
│   ├── oracle/                  # Scripts de inicialización Oracle
│   ├── sqlserver/               # Scripts de inicialización SQL Server
│   └── kafka/                   # Scripts de configuración Kafka
│
├── scripts/                     # 📁 Scripts de utilidad
│   ├── demo-crud-jdbc.sh        # Demo completo servicio JDBC
│   ├── demo-crud-odbc.sh        # Demo completo servicio ODBC
│   ├── kafka-consumer.sh        # Consumir eventos de Kafka
│   └── test-kafka-integration.sh # Prueba integración E2E
│
├── docs/                        # 📁 Documentación
│   ├── ARCHITECTURE.md          # Arquitectura del sistema
│   ├── PLATFORM-NOTES.md        # Notas específicas de plataforma
│   ├── SETUP-WINDOWS.md         # Guía instalación Windows
│   ├── SETUP-MACOS.md           # Guía instalación macOS
│   └── SETUP-LINUX.md           # Guía instalación Linux
│
├── docker-compose.yml           # 🐳 Orquestación de contenedores
├── PROJECT-STATUS.md            # Estado del proyecto
└── README.md                    # Este archivo
```

---

## Parte 1: Instalación del Middleware (Apache Kafka)

### ¿Qué vamos a hacer?

Instalar y configurar **Apache Kafka**, el middleware que actuará como capa de comunicación entre nuestros servicios. Usaremos **Docker** para simplificar la instalación.

### ¿Por qué Docker?

Docker permite ejecutar aplicaciones en "contenedores" aislados sin necesidad de instalar software directamente en tu sistema operativo. Es como tener mini-computadoras virtuales muy ligeras.

### Paso 1.1: Iniciar contenedores de infraestructura

El archivo `docker-compose.yml` define toda nuestra infraestructura:

```bash
# Navegar al directorio del proyecto
cd proyectoMiddleware

# Iniciar todos los contenedores (Kafka, Oracle, SQL Server)
docker compose up -d

# Verificar que los contenedores están corriendo
docker ps
```

**Salida esperada**:
```
NAMES                STATUS              PORTS
middleware-kafka     Up 2 minutes        0.0.0.0:9092->9092/tcp
middleware-oracle    Up 2 minutes        0.0.0.0:1521->1521/tcp
middleware-sqlserver Up 2 minutes        0.0.0.0:1433->1433/tcp
```

**¿Qué hace este comando?**
- `docker compose`: Orquesta múltiples contenedores definidos en docker-compose.yml
- `up`: Crea e inicia los contenedores
- `-d`: Modo "detached" (segundo plano), no bloquea la terminal

### Paso 1.2: Esperar a que las bases de datos inicialicen

Las bases de datos tardan 2-3 minutos en estar listas:

```bash
# Verificar logs de Oracle (esperar mensaje "DATABASE IS READY")
docker logs middleware-oracle --follow

# Verificar logs de SQL Server (esperar mensaje "SQL Server is now ready")
docker logs middleware-sqlserver --follow

# Presionar Ctrl+C para salir de los logs
```

### Paso 1.3: Crear el topic de Kafka

Un **topic** en Kafka es como un "canal" o "carpeta" donde se agrupan eventos relacionados. En nuestro caso, usaremos el topic `crud-events` para todos los eventos de creación, actualización y eliminación.

```bash
# Crear topic con 3 particiones
docker exec middleware-kafka kafka-topics \
    --create \
    --bootstrap-server localhost:9092 \
    --topic crud-events \
    --partitions 3 \
    --replication-factor 1

# Verificar que se creó correctamente
docker exec middleware-kafka kafka-topics \
    --list \
    --bootstrap-server localhost:9092
```

**¿Qué significan los parámetros?**
- `--topic crud-events`: Nombre del topic
- `--partitions 3`: Divide el topic en 3 particiones para paralelizar el procesamiento
- `--replication-factor 1`: Solo una copia de los datos (para desarrollo; en producción serían 3+)

**Salida esperada**:
```
Created topic crud-events.

crud-events
```

### Paso 1.4: Verificar instalación de Kafka

Prueba que Kafka está funcionando correctamente:

```bash
# Describir el topic (ver configuración)
docker exec middleware-kafka kafka-topics \
    --describe \
    --bootstrap-server localhost:9092 \
    --topic crud-events
```

**Salida esperada**:
```
Topic: crud-events      PartitionCount: 3       ReplicationFactor: 1
        Topic: crud-events      Partition: 0    Leader: 1       Replicas: 1     Isr: 1
        Topic: crud-events      Partition: 1    Leader: 1       Replicas: 1     Isr: 1
        Topic: crud-events      Partition: 2    Leader: 1       Replicas: 1     Isr: 1
```

✅ **¡Kafka está instalado y configurado!**

---

## Parte 2: Instalación de Servidores de Aplicación

### ¿Qué son los servidores de aplicación?

Un **servidor de aplicación** es un programa que ejecuta tu código y lo expone como un servicio web accesible mediante HTTP. En este proyecto usamos dos tecnologías diferentes:

1. **Ktor (Kotlin)**: Framework ligero que incluye su propio servidor embebido (Netty)
2. **Uvicorn + FastAPI (Python)**: Servidor ASGI que ejecuta aplicaciones FastAPI

### Servidor para el Servicio JDBC (Ktor/Netty)

**¿Qué es Ktor?**
Ktor es un framework web asíncrono de Kotlin que incluye un servidor embebido. No necesitas instalar Tomcat ni ningún servidor externo.

**¿Qué es Netty?**
Netty es un servidor de red de alto rendimiento escrito en Java, usado internamente por Ktor.

**Ventajas**:
- Rápido y eficiente (arquitectura asíncrona)
- JAR ejecutable standalone (no necesita servidor externo)
- Ideal para microservicios

### Servidor para el Servicio ODBC (Uvicorn + FastAPI)

**¿Qué es FastAPI?**
FastAPI es un framework web moderno de Python con validación automática de datos y generación de documentación.

**¿Qué es Uvicorn?**
Uvicorn es un servidor ASGI (interfaz de servidor web asíncrona) ultra rápido basado en uvloop.

**Ventajas**:
- Muy rápido (comparable a Node.js)
- Validación automática con Pydantic
- Documentación interactiva automática (Swagger UI)

### Instalación de Java Development Kit (JDK)

El JDK es necesario para compilar y ejecutar el servicio JDBC.

**Linux (Ubuntu/Debian)**:
```bash
# Instalar OpenJDK 17
sudo apt update
sudo apt install openjdk-17-jdk

# Verificar instalación
java -version
javac -version
```

**macOS**:
```bash
# Instalar con Homebrew
brew install openjdk@17

# Configurar JAVA_HOME
echo 'export JAVA_HOME=/opt/homebrew/Cellar/openjdk@17/17.0.16/libexec/openjdk.jdk/Contents/Home' >> ~/.zshrc
source ~/.zshrc

# Verificar
java -version
```

**Windows**:
1. Descargar JDK 17 de [Oracle](https://www.oracle.com/java/technologies/downloads/#java17) o [Adoptium](https://adoptium.net/)
2. Ejecutar el instalador
3. Configurar variable de entorno `JAVA_HOME` apuntando a la carpeta de instalación
4. Agregar `%JAVA_HOME%\bin` al PATH

### Instalación de Python

**Linux (Ubuntu/Debian)**:
```bash
# Python 3.11 generalmente ya viene instalado
python3 --version

# Si necesitas instalarlo:
sudo apt update
sudo apt install python3.11 python3.11-venv python3-pip
```

**macOS**:
```bash
# Instalar con Homebrew
brew install python@3.11

# Verificar
python3 --version
```

**Windows**:
1. Descargar Python 3.11 desde [python.org](https://www.python.org/downloads/)
2. Ejecutar instalador marcando "Add Python to PATH"
3. Verificar en CMD: `python --version`

✅ **¡Servidores de aplicación listos!**

---

## Parte 3: Programación de Servicios

### Servicio JDBC (Kotlin + Ktor)

#### ¿Qué tecnologías usa?

| Tecnología | ¿Para qué sirve? |
|------------|------------------|
| **Kotlin** | Lenguaje de programación moderno que corre en la JVM (100% compatible con Java) |
| **Ktor** | Framework web ligero y asíncrono para construir APIs REST |
| **JDBC** | API para conectarse a bases de datos relacionales desde Java/Kotlin |
| **HikariCP** | Pool de conexiones (reutiliza conexiones para mejor rendimiento) |
| **Oracle JDBC Driver** | Driver oficial de Oracle para conectividad JDBC |
| **Kafka Producer** | Cliente para publicar eventos a Apache Kafka |

#### Compilar el servicio JDBC

```bash
# Navegar al directorio del servicio
cd jdbc-oracle-kotlin

# Compilar el proyecto (primera vez puede tardar 5-10 min descargando dependencias)
./gradlew clean build

# Verificar que se compiló correctamente
ls -lh build/libs/
```

**¿Qué hace Gradle?**
- Descarga todas las dependencias (librerías) necesarias
- Compila el código Kotlin a bytecode de JVM
- Ejecuta pruebas unitarias (si existen)
- Genera el JAR ejecutable

#### Ejecutar el servicio JDBC

```bash
# Ejecutar en modo desarrollo (con recarga automática)
export JAVA_HOME=/ruta/a/tu/jdk
./gradlew run

# Alternativamente, ejecutar el JAR directamente
java -jar build/libs/jdbc-oracle-service.jar
```

**El servicio estará disponible en**: `http://localhost:8080`

**Logs esperados**:
```
[main] INFO  Application - Starting JDBC Oracle Kotlin Service
[main] INFO  DatabaseConfig - Initializing HikariCP connection pool for Oracle database
[main] INFO  HikariDataSource - Oracle-HikariCP-Pool - Start completed.
[main] INFO  DatabaseConfig - Database connection test successful
[main] INFO  KafkaConfig - Kafka producer initialized successfully
[main] INFO  Application - JDBC Oracle Kotlin Service started successfully
[main] INFO  Application - Application started in 0.844 seconds.
```

#### Verificar que el servicio funciona

```bash
# Probar endpoint de health check
curl http://localhost:8080/health

# Respuesta esperada:
# {"status":"healthy","database":"connected","kafka":"connected","service":"jdbc"}
```

### Servicio ODBC (Python + FastAPI)

#### ¿Qué tecnologías usa?

| Tecnología | ¿Para qué sirve? |
|------------|------------------|
| **Python** | Lenguaje de programación interpretado, fácil de aprender y muy versátil |
| **FastAPI** | Framework web moderno con validación automática y documentación interactiva |
| **pyodbc** | Librería Python para conectarse a bases de datos via ODBC |
| **Pydantic** | Validación de datos y serialización |
| **kafka-python** | Cliente Python para Apache Kafka |
| **Uvicorn** | Servidor ASGI de alto rendimiento |

#### Configurar entorno virtual Python

Un **entorno virtual** aísla las dependencias de este proyecto para no interferir con otros proyectos Python.

```bash
# Navegar al directorio del servicio
cd odbc-sqlserver-api

# Crear entorno virtual
python3 -m venv venv

# Activar entorno virtual
source venv/bin/activate  # macOS/Linux
# O en Windows:
.\venv\Scripts\activate

# Verás (venv) al inicio de tu terminal
```

#### Instalar dependencias

```bash
# Actualizar pip
pip install --upgrade pip

# Instalar todas las dependencias del proyecto
pip install -r requirements.txt

# Verificar que pyodbc puede encontrar el driver
python -c "import pyodbc; print(pyodbc.drivers())"
# Debe mostrar: ['ODBC Driver 18 for SQL Server']
```

**¿Qué contiene requirements.txt?**
```
fastapi==0.109.0          # Framework web
uvicorn[standard]==0.27.0 # Servidor ASGI
pydantic==2.5.3           # Validación de datos
pyodbc==5.0.1             # Conectividad ODBC
kafka-python==2.0.2       # Cliente Kafka
python-dotenv==1.0.0      # Carga variables de entorno
```

#### Configurar variables de entorno

```bash
# El archivo .env ya existe, pero verifica que tenga:
cat .env
```

**Contenido de .env**:
```bash
APP_PORT=8082                                # Puerto del servicio
SQLSERVER_HOST=localhost
SQLSERVER_PORT=1433
SQLSERVER_DATABASE=CrudDB
SQLSERVER_USER=crud_user
SQLSERVER_PASSWORD=CrudPass123!
SQLSERVER_DRIVER=ODBC Driver 18 for SQL Server
SQLSERVER_TRUST_CERT=yes                     # Aceptar certificado autofirmado
KAFKA_BOOTSTRAP_SERVERS=localhost:9092
KAFKA_TOPIC=crud-events
LOG_LEVEL=INFO
```

#### Ejecutar el servicio ODBC

```bash
# Ejecutar con recarga automática
python -m app.main

# O usando uvicorn directamente
uvicorn app.main:app --host 0.0.0.0 --port 8082 --reload
```

**El servicio estará disponible en**: `http://localhost:8082`

**Logs esperados**:
```
INFO:     Started server process [12345]
INFO:     Waiting for application startup.
INFO:     Starting ODBC SQL Server API
INFO:     Database connection initialized
INFO:     Kafka producer initialized
INFO:     ODBC SQL Server API started successfully
INFO:     Application startup complete.
INFO:     Uvicorn running on http://0.0.0.0:8082
```

#### Verificar que el servicio funciona

```bash
# Probar endpoint de health check
curl http://localhost:8082/health

# Respuesta esperada:
# {"status":"healthy","database":"connected","kafka":"connected","service":"odbc"}

# Visitar documentación interactiva (Swagger UI)
# Abrir en navegador: http://localhost:8082/docs
```

✅ **¡Ambos servicios están programados y ejecutándose!**

---

## Parte 4: Conexión a Bases de Datos

### Conexión JDBC a Oracle Database

#### ¿Cómo funciona JDBC?

JDBC establece una conexión directa entre tu aplicación Java/Kotlin y la base de datos Oracle usando un **driver JDBC** proporcionado por Oracle.

**Flujo de conexión JDBC**:
1. Cargar el driver JDBC de Oracle (`oracle.jdbc.OracleDriver`)
2. Construir URL de conexión: `jdbc:oracle:thin:@localhost:1521/XEPDB1`
3. Establecer conexión con usuario/contraseña
4. Ejecutar queries SQL usando `Statement` o `PreparedStatement`
5. Procesar resultados con `ResultSet`

#### Pool de conexiones con HikariCP

**Problema**: Crear una conexión nueva por cada petición es lento (100-200ms)
**Solución**: HikariCP mantiene un **pool** (conjunto) de conexiones reutilizables

**Configuración en el código** (`DatabaseConfig.kt`):
```kotlin
val config = HikariConfig().apply {
    jdbcUrl = "jdbc:oracle:thin:@localhost:1521/XEPDB1"
    username = "crud_user"
    password = "crud_pass"
    driverClassName = "oracle.jdbc.OracleDriver"

    // Configuración del pool
    maximumPoolSize = 10      // Máximo 10 conexiones simultáneas
    minimumIdle = 5           // Mínimo 5 conexiones siempre activas
    connectionTimeout = 30000 // Timeout de 30 segundos
    idleTimeout = 600000      // Cerrar conexiones inactivas después de 10 min
    maxLifetime = 1800000     // Vida máxima de conexión: 30 min
}

val dataSource = HikariDataSource(config)
```

**Beneficios**:
- **Rendimiento**: Respuestas en ~10-20ms (vs 100-200ms sin pool)
- **Escalabilidad**: Maneja múltiples peticiones concurrentes
- **Gestión automática**: HikariCP mantiene las conexiones saludables

#### Verificar conexión a Oracle

```bash
# Conectarse directamente a Oracle usando SQLPlus
docker exec -it middleware-oracle sqlplus crud_user/crud_pass@XEPDB1

# Dentro de SQLPlus, ejecutar:
SQL> SELECT COUNT(*) FROM customers;
SQL> SELECT * FROM customers;
SQL> EXIT;

# Probar desde el servicio JDBC
curl http://localhost:8080/jdbc/customers
```

### Conexión ODBC a SQL Server

#### ¿Cómo funciona ODBC?

ODBC usa un **driver manager** del sistema operativo que intermedia entre tu aplicación y los drivers de bases de datos.

**Flujo de conexión ODBC**:
1. Configurar un DSN (Data Source Name) en el sistema operativo
2. Instalar ODBC Driver 18 for SQL Server
3. La aplicación Python usa pyodbc para conectarse al DSN
4. pyodbc traduce las llamadas a comandos ODBC estándar
5. El driver ODBC ejecuta los comandos en SQL Server

#### Instalar driver ODBC para SQL Server

**macOS**:
```bash
# Agregar repositorio de Microsoft
brew tap microsoft/mssql-release https://github.com/Microsoft/homebrew-mssql-release

# Instalar driver ODBC
HOMEBREW_ACCEPT_EULA=Y brew install msodbcsql18 mssql-tools18

# Verificar instalación
odbcinst -q -d
```

**Linux (Ubuntu/Debian)**:
```bash
# Agregar clave y repositorio de Microsoft
curl https://packages.microsoft.com/keys/microsoft.asc | sudo apt-key add -
curl https://packages.microsoft.com/config/ubuntu/22.04/prod.list | sudo tee /etc/apt/sources.list.d/mssql-release.list

# Actualizar e instalar
sudo apt-get update
sudo ACCEPT_EULA=Y apt-get install -y msodbcsql18 mssql-tools18 unixodbc-dev

# Verificar
odbcinst -q -d
```

**Windows**:
- Generalmente ya viene preinstalado
- Si no: descargar de [Microsoft Download Center](https://docs.microsoft.com/en-us/sql/connect/odbc/download-odbc-driver-for-sql-server)

#### Configurar cadena de conexión ODBC

En el código Python (`database.py`), la conexión se construye así:

```python
connection_string = (
    "DRIVER={ODBC Driver 18 for SQL Server};"
    "SERVER=localhost,1433;"
    "DATABASE=CrudDB;"
    "UID=crud_user;"
    "PWD=CrudPass123!;"
    "TrustServerCertificate=yes;"  # Necesario para certificados locales
)

connection = pyodbc.connect(connection_string)
```

**Componentes de la cadena**:
- `DRIVER`: Especifica qué driver ODBC usar
- `SERVER`: Host y puerto del servidor SQL
- `DATABASE`: Nombre de la base de datos
- `UID/PWD`: Credenciales
- `TrustServerCertificate`: Acepta certificados autofirmados (solo desarrollo)

#### Verificar conexión a SQL Server

```bash
# Conectarse directamente usando sqlcmd
docker exec -it middleware-sqlserver /opt/mssql-tools/bin/sqlcmd \
    -S localhost -U crud_user -P 'CrudPass123!' -d CrudDB

# Dentro de sqlcmd:
1> SELECT COUNT(*) FROM customers;
2> GO

1> SELECT * FROM customers;
2> GO

1> EXIT

# Probar desde el servicio ODBC
curl http://localhost:8082/odbc/customers
```

### Comparación JDBC vs ODBC

| Característica | JDBC | ODBC |
|----------------|------|------|
| **Lenguajes** | Solo Java/JVM | Multiplataforma (Python, C, C++, PHP) |
| **Rendimiento** | Más rápido (nativo) | Ligeramente más lento (capa extra) |
| **Configuración** | Solo código | Requiere configuración del SO |
| **Portabilidad** | Cambiar driver en código | Cambiar DSN, código igual |
| **Uso común** | Aplicaciones Java empresariales | Scripts, herramientas, integraciones |

✅ **¡Conexiones a ambas bases de datos configuradas!**

---

## Pruebas y Verificación

### 1. Prueba del Servicio JDBC

Ejecuta el script de demostración completo:

```bash
# Script automático que prueba todas las operaciones CRUD
./scripts/demo-crud-jdbc.sh
```

**¿Qué hace este script?**
1. Verifica que el servicio esté corriendo
2. **CREATE**: Crea un nuevo cliente
3. **READ**: Lee el cliente creado por ID
4. **UPDATE**: Actualiza el nombre/email del cliente
5. **READ ALL**: Lista todos los clientes
6. **DELETE**: Elimina el cliente
7. Verifica que los eventos se publicaron en Kafka

**Salida esperada**:
```
=========================================
JDBC Oracle CRUD Operations Demo
=========================================

✓ Service is healthy
✓ Customer created with ID: 25
✓ Retrieved customer
✓ Customer updated
✓ Retrieved all customers (count: 5)
✓ Customer deleted successfully
✓ Kafka events verified

=========================================
JDBC CRUD Operations Demo Completed
=========================================
```

### 2. Prueba del Servicio ODBC

```bash
# Script automático para servicio ODBC
./scripts/demo-crud-odbc.sh
```

Realiza las mismas operaciones pero contra SQL Server vía ODBC.

### 3. Verificar eventos en Kafka

Kafka almacena todos los eventos. Podemos consumirlos para ver qué se publicó:

```bash
# Consumir eventos desde el inicio
docker exec middleware-kafka kafka-console-consumer \
    --bootstrap-server localhost:9092 \
    --topic crud-events \
    --from-beginning \
    --property print.key=true \
    --property key.separator=" => " \
    --max-messages 10
```

**Salida esperada** (eventos en formato JSON):
```
customer-25 => {"eventType":"CREATE","entityType":"customer","entityId":25,"timestamp":"2025-10-08T23:33:52Z","source":"jdbc-service","data":{"id":25,"name":"Test User","email":"test@example.com"}}

customer-25 => {"eventType":"UPDATE","entityType":"customer","entityId":25,"timestamp":"2025-10-08T23:35:14Z","source":"jdbc-service","data":{"id":25,"name":"Updated User","email":"updated@test.com"}}

customer-25 => {"eventType":"DELETE","entityType":"customer","entityId":25,"timestamp":"2025-10-08T23:36:02Z","source":"jdbc-service"}

customer-12 => {"eventType":"CREATE","entityType":"customer","entityId":12,"timestamp":"2025-10-08T23:40:15Z","source":"odbc-service","data":{"id":12,"name":"Python User","email":"python@example.com"}}
```

**Interpretación**:
- Cada línea es un evento
- **Key** (`customer-25`): Identifica al cliente (garantiza orden)
- **Value** (JSON): Contiene tipo de evento, timestamp, fuente y datos
- Eventos de **ambos servicios** (jdbc-service y odbc-service) aparecen en el mismo topic

### 4. Prueba de integración end-to-end

Script completo que prueba ambos servicios y verifica Kafka:

```bash
# Prueba integración completa
./scripts/test-kafka-integration.sh
```

**¿Qué verifica?**
1. ✅ Kafka está corriendo
2. ✅ Oracle está corriendo
3. ✅ Servicio JDBC responde
4. ✅ Crea un cliente vía JDBC
5. ✅ Verifica evento CREATE en Kafka
6. ✅ Actualiza el cliente
7. ✅ Verifica evento UPDATE en Kafka
8. ✅ Elimina el cliente
9. ✅ Verifica evento DELETE en Kafka

### 5. Pruebas manuales con curl

**Crear cliente (JDBC)**:
```bash
curl -X POST http://localhost:8080/jdbc/customers \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Manual Test User",
    "email": "manual@test.com"
  }'

# Respuesta:
# {"success":true,"data":{"id":30,"name":"Manual Test User","email":"manual@test.com","createdAt":"2025-10-09T00:15:42Z"}}
```

**Listar clientes (JDBC)**:
```bash
curl http://localhost:8080/jdbc/customers

# Respuesta:
# {"success":true,"data":[{"id":1,"name":"John Doe",...},{"id":30,"name":"Manual Test User",...}]}
```

**Actualizar cliente (ODBC)**:
```bash
curl -X PUT http://localhost:8082/odbc/customers/12 \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Updated Python User",
    "email": "updated.python@test.com"
  }'
```

**Eliminar cliente (JDBC)**:
```bash
curl -X DELETE http://localhost:8080/jdbc/customers/30
# Respuesta HTTP 204 No Content (éxito)
```

### 6. Documentación interactiva (solo ODBC/FastAPI)

FastAPI genera automáticamente documentación interactiva:

**Abrir en navegador**:
- Swagger UI: `http://localhost:8082/docs`
- ReDoc: `http://localhost:8082/redoc`

Desde la interfaz Swagger puedes:
- Ver todos los endpoints disponibles
- Probar cada endpoint directamente desde el navegador
- Ver esquemas de datos (request/response)
- Ejecutar peticiones sin necesidad de curl

### Checklist de verificación

Marca cuando completes cada ítem:

- [ ] Kafka está corriendo y topic `crud-events` existe
- [ ] Oracle Database responde correctamente
- [ ] SQL Server responde correctamente
- [ ] Servicio JDBC health check retorna "healthy"
- [ ] Servicio ODBC health check retorna "healthy"
- [ ] Puedo crear un cliente vía JDBC
- [ ] Puedo listar clientes vía JDBC
- [ ] Puedo crear un cliente vía ODBC
- [ ] Puedo listar clientes vía ODBC
- [ ] Eventos aparecen en Kafka cuando creo/actualizo/elimino clientes
- [ ] Script `test-kafka-integration.sh` pasa exitosamente

✅ **¡Sistema completamente funcional y verificado!**

---

## Documentación Adicional

### Guías de instalación específicas por plataforma

- 📘 [Guía de instalación para Windows](docs/SETUP-WINDOWS.md)
- 📗 [Guía de instalación para macOS](docs/SETUP-MACOS.md)
- 📕 [Guía de instalación para Linux](docs/SETUP-LINUX.md)

### Documentación técnica

- 🏗️ [Arquitectura del sistema](docs/ARCHITECTURE.md) - Diagramas y flujos detallados
- 🐛 [Guía de troubleshooting](docs/TROUBLESHOOTING.md) - Solución de problemas comunes
- 🖥️ [Notas de compatibilidad de plataforma](docs/PLATFORM-NOTES.md) - Limitaciones ARM64/x86_64
- 📊 [Estado del proyecto](PROJECT-STATUS.md) - Status completo de implementación

### Endpoints de la API

#### Servicio JDBC (Puerto 8080)

**Base URL**: `http://localhost:8080/jdbc`

| Método | Endpoint | Descripción | Body |
|--------|----------|-------------|------|
| GET | `/health` | Health check | - |
| GET | `/customers` | Listar todos los clientes | - |
| GET | `/customers/{id}` | Obtener cliente por ID | - |
| POST | `/customers` | Crear nuevo cliente | `{"name":"string","email":"string"}` |
| PUT | `/customers/{id}` | Actualizar cliente | `{"name":"string","email":"string"}` |
| DELETE | `/customers/{id}` | Eliminar cliente | - |

#### Servicio ODBC (Puerto 8082)

**Base URL**: `http://localhost:8082/odbc`

Misma estructura de endpoints que el servicio JDBC.

### Estructura de eventos Kafka

**Topic**: `crud-events`

**Formato de eventos**:
```json
{
  "eventType": "CREATE|UPDATE|DELETE",
  "entityType": "customer",
  "entityId": 123,
  "timestamp": "2025-10-09T00:15:42.123Z",
  "source": "jdbc-service|odbc-service",
  "data": {
    "id": 123,
    "name": "Customer Name",
    "email": "customer@example.com",
    "createdAt": "2025-10-09T00:15:42.123Z"
  }
}
```

**Key del mensaje**: `customer-{id}` (ej: `customer-123`)

---

## Solución de Problemas Comunes

### Error: "Puerto ya en uso"

```bash
# Ver qué proceso usa el puerto
lsof -i :8080   # Servicio JDBC
lsof -i :8082   # Servicio ODBC
lsof -i :9092   # Kafka

# Matar el proceso
kill -9 <PID>
```

### Error: "Cannot connect to Oracle/SQL Server"

```bash
# Reiniciar contenedores
docker compose restart oracle sqlserver

# Ver logs para errores
docker logs middleware-oracle
docker logs middleware-sqlserver

# Verificar que están corriendo
docker ps | grep middleware
```

### Error: Kafka "Out of Memory" en Apple Silicon (ARM64)

**Problema conocido**: Kafka falla con exit code 137 (OOM) cuando se ejecuta junto con Oracle en Mac ARM64.

**Solución**:
1. Usar solo el servicio JDBC + Oracle (funcional en ARM64)
2. Para pruebas completas, usar Linux x86_64 o Windows
3. Alternativamente, conectar a SQL Server remoto

Ver [docs/PLATFORM-NOTES.md](docs/PLATFORM-NOTES.md) para más detalles.

### Error: "pyodbc.Error: Driver not found"

```bash
# Verificar drivers instalados
python -c "import pyodbc; print(pyodbc.drivers())"

# Si no aparece "ODBC Driver 18 for SQL Server":
# Reinstalar driver según tu plataforma (ver Parte 4)
```

### Logs detallados

```bash
# Ver logs en tiempo real de servicios Docker
docker compose logs -f kafka
docker compose logs -f oracle
docker compose logs -f sqlserver

# Ver logs del servicio JDBC (si ejecutas con gradlew run)
# Aparecen directamente en la terminal

# Ver logs del servicio ODBC
# Aparecen directamente en la terminal donde ejecutaste uvicorn
```

---

## Resumen de Componentes

### Middleware (Capa de integración)
- **Apache Kafka 7.6.0**: Plataforma de streaming de eventos que permite comunicación asíncrona y desacoplada entre servicios

### Bases de Datos
- **Oracle XE 21c**: Base de datos relacional empresarial, conectada vía JDBC desde Kotlin
- **SQL Server 2022 / Azure SQL Edge**: Base de datos relacional Microsoft, conectada vía ODBC desde Python

### Servicios de aplicación
- **Servicio JDBC** (Puerto 8080):
  - Lenguaje: Kotlin 1.9.22
  - Framework: Ktor 2.3.7 (servidor embebido Netty)
  - Conectividad: JDBC + HikariCP (pool de conexiones)
  - Base de datos: Oracle XE

- **Servicio ODBC** (Puerto 8082):
  - Lenguaje: Python 3.11
  - Framework: FastAPI + Uvicorn
  - Conectividad: pyodbc (ODBC Driver 18)
  - Base de datos: SQL Server

### Tecnologías transversales
- **Docker + Docker Compose**: Containerización y orquestación de infraestructura
- **REST API**: Protocolo de comunicación HTTP entre clientes y servicios
- **JSON**: Formato de intercambio de datos
- **Event-Driven Architecture**: Patrón arquitectural basado en eventos

---

## Autores

**Integrantes del equipo**:
- López Nava Joshua Ivan
- Gomez Ramirez Angelo
- Salgado Miranda Jorge
- Oropeza Sánchez Guadalupe Monserrat

**Asignatura**: Administración de Servicios de Internet (ASI)
**Práctica**: #6 - Middleware y Conectividad a Bases de Datos
**Institución**: [UNAM, Facultad de Ingenieria]
**Año**: 2025

---

## Licencia

Este proyecto es de uso académico únicamente. Desarrollado con fines educativos para la materia de Administración de Servicios de Internet.

---

**¿Preguntas o problemas?**

1. Revisa la [documentación de troubleshooting](docs/TROUBLESHOOTING.md)
2. Verifica los logs de los servicios
3. Consulta las guías específicas de plataforma en `docs/`
4. Revisa el [estado del proyecto](PROJECT-STATUS.md) para limitaciones conocidas

---

**Fin del README**
