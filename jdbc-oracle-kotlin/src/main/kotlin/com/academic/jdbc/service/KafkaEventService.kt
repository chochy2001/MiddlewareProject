package com.academic.jdbc.service

import com.academic.jdbc.config.KafkaConfig
import com.academic.jdbc.model.Customer
import kotlinx.serialization.Serializable
import kotlinx.serialization.encodeToString
import kotlinx.serialization.json.Json
import org.apache.kafka.clients.producer.ProducerRecord
import org.slf4j.LoggerFactory
import java.time.Instant

/**
 * Service for publishing CRUD events to Kafka
 * Publishes events to the 'crud-events' topic
 */
class KafkaEventService {
    private val logger = LoggerFactory.getLogger(KafkaEventService::class.java)
    private val producer = KafkaConfig.getProducer()
    private val json = Json { prettyPrint = false }

    companion object {
        const val TOPIC_NAME = "crud-events"
        const val SOURCE = "jdbc"
    }

    /**
     * Publish a CRUD event to Kafka
     *
     * @param operation The operation type: "create", "update", or "delete"
     * @param customerId The customer ID affected by the operation
     * @param payload The customer data (null for delete operations)
     */
    fun publishEvent(operation: String, customerId: Int, payload: CustomerPayload?) {
        try {
            val event = KafkaEvent(
                source = SOURCE,
                op = operation,
                entity = "customers",
                id = customerId,
                payload = payload,
                timestamp = Instant.now().toString()
            )

            val eventJson = json.encodeToString(event)
            val key = "customers:$customerId"

            logger.info("Publishing Kafka event: op=$operation, id=$customerId")
            logger.debug("Event payload: $eventJson")

            val record = ProducerRecord(TOPIC_NAME, key, eventJson)

            producer.send(record) { metadata, exception ->
                if (exception != null) {
                    logger.error("Failed to publish event for customer $customerId", exception)
                } else {
                    logger.info(
                        "Event published successfully: " +
                                "topic=${metadata.topic()}, " +
                                "partition=${metadata.partition()}, " +
                                "offset=${metadata.offset()}"
                    )
                }
            }

            // Flush to ensure event is sent
            producer.flush()
        } catch (e: Exception) {
            logger.error("Error publishing Kafka event", e)
            throw e
        }
    }

    /**
     * Create payload from Customer entity
     */
    fun customerToPayload(customer: Customer): CustomerPayload {
        return CustomerPayload(
            name = customer.name,
            email = customer.email
        )
    }
}

/**
 * Kafka event schema matching the contract specification
 */
@Serializable
data class KafkaEvent(
    val source: String,
    val op: String,
    val entity: String,
    val id: Int,
    val payload: CustomerPayload?,
    val timestamp: String
)

/**
 * Customer payload for Kafka events
 */
@Serializable
data class CustomerPayload(
    val name: String,
    val email: String
)
