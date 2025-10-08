"""
Database configuration for SQL Server using pyodbc
"""
import os
import pyodbc
import logging
from typing import Optional
from dotenv import load_dotenv

# Load environment variables
load_dotenv()

logger = logging.getLogger(__name__)


class DatabaseConfig:
    """Database configuration and connection management"""

    _connection: Optional[pyodbc.Connection] = None

    @staticmethod
    def get_connection_string() -> str:
        """Build SQL Server connection string"""
        host = os.getenv("SQLSERVER_HOST", "localhost")
        port = os.getenv("SQLSERVER_PORT", "1433")
        database = os.getenv("SQLSERVER_DATABASE", "CrudDB")
        user = os.getenv("SQLSERVER_USER", "crud_user")
        password = os.getenv("SQLSERVER_PASSWORD", "CrudPass123!")
        driver = os.getenv("SQLSERVER_DRIVER", "ODBC Driver 18 for SQL Server")
        trust_cert = os.getenv("SQLSERVER_TRUST_CERT", "yes")

        connection_string = (
            f"DRIVER={{{driver}}};"
            f"SERVER={host},{port};"
            f"DATABASE={database};"
            f"UID={user};"
            f"PWD={password};"
            f"TrustServerCertificate={trust_cert};"
        )

        return connection_string

    @classmethod
    def get_connection(cls) -> pyodbc.Connection:
        """Get or create database connection"""
        if cls._connection is None or cls._connection.closed:
            try:
                connection_string = cls.get_connection_string()
                logger.info("Creating new database connection")
                cls._connection = pyodbc.connect(connection_string)
                logger.info("Database connection established successfully")
            except Exception as e:
                logger.error(f"Failed to connect to database: {e}")
                raise

        return cls._connection

    @classmethod
    def close_connection(cls):
        """Close database connection"""
        if cls._connection and not cls._connection.closed:
            cls._connection.close()
            logger.info("Database connection closed")

    @classmethod
    def test_connection(cls) -> bool:
        """Test database connectivity"""
        try:
            conn = cls.get_connection()
            cursor = conn.cursor()
            cursor.execute("SELECT 1")
            cursor.close()
            return True
        except Exception as e:
            logger.error(f"Database connection test failed: {e}")
            return False
