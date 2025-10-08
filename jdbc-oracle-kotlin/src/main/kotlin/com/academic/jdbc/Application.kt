package com.academic.jdbc

import com.academic.jdbc.config.DatabaseConfig
import com.academic.jdbc.config.KafkaConfig
import com.academic.jdbc.routes.customerRoutes
import io.ktor.serialization.kotlinx.json.*
import io.ktor.server.application.*
import io.ktor.server.engine.*
import io.ktor.server.plugins.contentnegotiation.*
import io.ktor.server.response.*
import io.ktor.server.routing.*
import kotlinx.serialization.json.Json
import org.slf4j.LoggerFactory
import io.ktor.server.netty.EngineMain

/**
 * Main Ktor application module
 * Configures the application for standalone deployment with Netty
 */
fun main(args: Array<String>): Unit = io.ktor.server.netty.EngineMain.main(args)

fun Application.module() {
    val logger = LoggerFactory.getLogger("Application")

    logger.info("Starting JDBC Oracle Kotlin Service")

    // Initialize database connection pool
    try {
        DatabaseConfig.getDataSource()
        logger.info("Database connection pool initialized")
    } catch (e: Exception) {
        logger.error("Failed to initialize database", e)
        throw e
    }

    // Initialize Kafka producer
    try {
        KafkaConfig.getProducer()
        logger.info("Kafka producer initialized")
    } catch (e: Exception) {
        logger.error("Failed to initialize Kafka producer", e)
        throw e
    }

    // Install plugins
    install(ContentNegotiation) {
        json(Json {
            prettyPrint = true
            isLenient = true
            ignoreUnknownKeys = true
        })
    }

    // Configure routing
    routing {
        get("/") {
            call.respondText("JDBC Oracle Kotlin Service is running")
        }

        get("/health") {
            try {
                // Test database connection
                DatabaseConfig.getDataSource().connection.use { conn ->
                    conn.prepareStatement("SELECT 1 FROM DUAL").executeQuery()
                }

                call.respond(
                    mapOf(
                        "status" to "healthy",
                        "database" to "connected",
                        "kafka" to "connected",
                        "service" to "jdbc"
                    )
                )
            } catch (e: Exception) {
                logger.error("Health check failed", e)
                call.respond(
                    mapOf(
                        "status" to "unhealthy",
                        "error" to e.message
                    )
                )
            }
        }

        // Customer routes under /jdbc prefix for Tomcat deployment
        route("/jdbc") {
            customerRoutes()
        }
    }

    // Shutdown hooks
    environment.monitor.subscribe(ApplicationStopping) {
        logger.info("Application stopping, cleaning up resources...")
        try {
            KafkaConfig.close()
            DatabaseConfig.close()
            logger.info("Resources cleaned up successfully")
        } catch (e: Exception) {
            logger.error("Error during cleanup", e)
        }
    }

    logger.info("JDBC Oracle Kotlin Service started successfully")
}
