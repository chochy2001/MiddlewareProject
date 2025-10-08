"""
Main FastAPI application for ODBC SQL Server API
"""
import os
import logging
from contextlib import asynccontextmanager
from fastapi import FastAPI, status
from fastapi.responses import JSONResponse
from dotenv import load_dotenv

from app.config.database import DatabaseConfig
from app.config.kafka import KafkaConfig
from app.routes.customers import router as customers_router

# Load environment variables
load_dotenv()

# Configure logging
logging.basicConfig(
    level=os.getenv("LOG_LEVEL", "INFO"),
    format="%(asctime)s - %(name)s - %(levelname)s - %(message)s"
)

logger = logging.getLogger(__name__)


@asynccontextmanager
async def lifespan(app: FastAPI):
    """
    Application lifespan handler for startup and shutdown events
    """
    # Startup
    logger.info("Starting ODBC SQL Server API")

    # Initialize database connection
    try:
        DatabaseConfig.get_connection()
        logger.info("Database connection initialized")
    except Exception as e:
        logger.error(f"Failed to initialize database: {e}")
        raise

    # Initialize Kafka producer
    try:
        KafkaConfig.get_producer()
        logger.info("Kafka producer initialized")
    except Exception as e:
        logger.error(f"Failed to initialize Kafka producer: {e}")
        raise

    logger.info("ODBC SQL Server API started successfully")

    yield

    # Shutdown
    logger.info("Shutting down ODBC SQL Server API")

    try:
        KafkaConfig.close_producer()
        DatabaseConfig.close_connection()
        logger.info("Resources cleaned up successfully")
    except Exception as e:
        logger.error(f"Error during cleanup: {e}")


# Create FastAPI application
app = FastAPI(
    title=os.getenv("APP_NAME", "ODBC SQL Server API"),
    version=os.getenv("APP_VERSION", "1.0.0"),
    description="CRUD API for SQL Server using ODBC with Kafka integration",
    lifespan=lifespan
)


# Include routers
app.include_router(customers_router)


@app.get("/", tags=["root"])
async def root():
    """Root endpoint"""
    return {
        "service": "ODBC SQL Server API",
        "status": "running",
        "version": os.getenv("APP_VERSION", "1.0.0")
    }


@app.get("/health", tags=["health"])
async def health_check():
    """
    Health check endpoint

    Verifies database and Kafka connectivity
    """
    health_status = {
        "status": "healthy",
        "service": "odbc",
        "database": "unknown",
        "kafka": "unknown"
    }

    # Check database connection
    try:
        if DatabaseConfig.test_connection():
            health_status["database"] = "connected"
        else:
            health_status["database"] = "disconnected"
            health_status["status"] = "unhealthy"
    except Exception as e:
        logger.error(f"Health check - database error: {e}")
        health_status["database"] = "error"
        health_status["status"] = "unhealthy"

    # Check Kafka producer
    try:
        producer = KafkaConfig.get_producer()
        if producer:
            health_status["kafka"] = "connected"
        else:
            health_status["kafka"] = "disconnected"
            health_status["status"] = "unhealthy"
    except Exception as e:
        logger.error(f"Health check - Kafka error: {e}")
        health_status["kafka"] = "error"
        health_status["status"] = "unhealthy"

    status_code = status.HTTP_200_OK if health_status["status"] == "healthy" else status.HTTP_503_SERVICE_UNAVAILABLE

    return JSONResponse(content=health_status, status_code=status_code)


if __name__ == "__main__":
    import uvicorn

    port = int(os.getenv("APP_PORT", "8082"))

    uvicorn.run(
        "app.main:app",
        host="0.0.0.0",
        port=port,
        reload=True,
        log_level=os.getenv("LOG_LEVEL", "info").lower()
    )
