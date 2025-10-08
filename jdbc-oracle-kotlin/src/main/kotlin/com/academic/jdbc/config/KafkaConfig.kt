package com.academic.jdbc.config

import io.github.cdimascio.dotenv.dotenv
import org.apache.kafka.clients.producer.KafkaProducer
import org.apache.kafka.clients.producer.ProducerConfig
import org.apache.kafka.common.serialization.StringSerializer
import org.slf4j.LoggerFactory
import java.util.Properties

/**
 * Kafka producer configuration
 * Reads Kafka bootstrap servers from environment variables
 */
object KafkaConfig {
    private val logger = LoggerFactory.getLogger(KafkaConfig::class.java)

    private val dotenv = try {
        dotenv {
            ignoreIfMissing = true
        }
    } catch (e: Exception) {
        logger.warn("No .env file found, using system environment variables")
        null
    }

    private val KAFKA_BOOTSTRAP = dotenv?.get("KAFKA_BOOTSTRAP")
        ?: System.getenv("KAFKA_BOOTSTRAP")
        ?: "localhost:9092"

    private val producer by lazy {
        logger.info("Initializing Kafka producer")
        logger.info("Kafka Bootstrap Servers: $KAFKA_BOOTSTRAP")

        val props = Properties().apply {
            put(ProducerConfig.BOOTSTRAP_SERVERS_CONFIG, KAFKA_BOOTSTRAP)
            put(ProducerConfig.KEY_SERIALIZER_CLASS_CONFIG, StringSerializer::class.java.name)
            put(ProducerConfig.VALUE_SERIALIZER_CLASS_CONFIG, StringSerializer::class.java.name)

            // Reliability settings
            put(ProducerConfig.ACKS_CONFIG, "all")
            put(ProducerConfig.RETRIES_CONFIG, 3)
            put(ProducerConfig.MAX_IN_FLIGHT_REQUESTS_PER_CONNECTION, 5)
            put(ProducerConfig.ENABLE_IDEMPOTENCE_CONFIG, true)

            // Performance settings
            put(ProducerConfig.COMPRESSION_TYPE_CONFIG, "snappy")
            put(ProducerConfig.BATCH_SIZE_CONFIG, 16384)
            put(ProducerConfig.LINGER_MS_CONFIG, 10)

            // Client ID for identification
            put(ProducerConfig.CLIENT_ID_CONFIG, "jdbc-oracle-service")
        }

        try {
            KafkaProducer<String, String>(props).also {
                logger.info("Kafka producer initialized successfully")
            }
        } catch (e: Exception) {
            logger.error("Failed to initialize Kafka producer", e)
            throw e
        }
    }

    @JvmName("getKafkaProducer")
    fun getProducer(): KafkaProducer<String, String> = producer

    /**
     * Close the Kafka producer on application shutdown
     */
    fun close() {
        logger.info("Closing Kafka producer")
        producer.close()
    }
}
