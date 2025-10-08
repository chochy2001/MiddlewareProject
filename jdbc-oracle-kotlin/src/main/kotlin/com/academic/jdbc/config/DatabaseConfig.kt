package com.academic.jdbc.config

import com.zaxxer.hikari.HikariConfig
import com.zaxxer.hikari.HikariDataSource
import io.github.cdimascio.dotenv.dotenv
import org.slf4j.LoggerFactory
import javax.sql.DataSource

/**
 * Database configuration using HikariCP connection pool
 * Reads Oracle connection details from environment variables
 */
object DatabaseConfig {
    private val logger = LoggerFactory.getLogger(DatabaseConfig::class.java)

    private val dotenv = try {
        dotenv {
            ignoreIfMissing = true
        }
    } catch (e: Exception) {
        logger.warn("No .env file found, using system environment variables")
        null
    }

    private val ORACLE_URL = dotenv?.get("ORACLE_URL")
        ?: System.getenv("ORACLE_URL")
        ?: "jdbc:oracle:thin:@localhost:1521/XEPDB1"

    private val ORACLE_USER = dotenv?.get("ORACLE_USER")
        ?: System.getenv("ORACLE_USER")
        ?: "crud_user"

    private val ORACLE_PASSWORD = dotenv?.get("ORACLE_PASSWORD")
        ?: System.getenv("ORACLE_PASSWORD")
        ?: "crud_pass"

    private val dataSource: HikariDataSource by lazy {
        logger.info("Initializing HikariCP connection pool for Oracle database")
        logger.info("Oracle URL: $ORACLE_URL")
        logger.info("Oracle User: $ORACLE_USER")

        val config = HikariConfig().apply {
            jdbcUrl = ORACLE_URL
            username = ORACLE_USER
            password = ORACLE_PASSWORD
            driverClassName = "oracle.jdbc.OracleDriver"

            // Connection pool settings
            maximumPoolSize = 10
            minimumIdle = 2
            connectionTimeout = 30000  // 30 seconds
            idleTimeout = 600000       // 10 minutes
            maxLifetime = 1800000      // 30 minutes

            // Connection test query
            connectionTestQuery = "SELECT 1 FROM DUAL"

            // Pool name for logging
            poolName = "Oracle-HikariCP-Pool"

            // Enable connection validation
            isAutoCommit = true
            transactionIsolation = "TRANSACTION_READ_COMMITTED"
        }

        try {
            HikariDataSource(config).also {
                logger.info("HikariCP connection pool initialized successfully")
                // Test connection
                it.connection.use { conn ->
                    val result = conn.prepareStatement("SELECT 1 FROM DUAL").executeQuery()
                    if (result.next()) {
                        logger.info("Database connection test successful")
                    }
                }
            }
        } catch (e: Exception) {
            logger.error("Failed to initialize database connection pool", e)
            throw e
        }
    }

    fun getDataSource(): DataSource = dataSource

    /**
     * Close the connection pool on application shutdown
     */
    fun close() {
        logger.info("Closing HikariCP connection pool")
        dataSource.close()
    }
}
