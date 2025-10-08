package com.academic.jdbc.service

import com.academic.jdbc.dao.CustomerDao
import com.academic.jdbc.model.CreateCustomerRequest
import com.academic.jdbc.model.Customer
import com.academic.jdbc.model.UpdateCustomerRequest
import org.slf4j.LoggerFactory

/**
 * Business logic layer for customer operations
 * Handles validation and orchestrates DAO and Kafka operations
 */
class CustomerService {
    private val logger = LoggerFactory.getLogger(CustomerService::class.java)
    private val customerDao = CustomerDao()
    private val kafkaEventService = KafkaEventService()

    // Validation regex patterns
    private val emailPattern = Regex("^[A-Za-z0-9+_.-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$")

    /**
     * Create a new customer
     *
     * @throws IllegalArgumentException if validation fails
     */
    fun createCustomer(request: CreateCustomerRequest): Customer {
        // VR-001: name is required
        validateRequired(request.name, "name")
        // VR-002: email is required
        validateRequired(request.email, "email")

        // VR-003: name max length 100
        validateLength(request.name, "name", 1, 100)
        // VR-004: email max length 120
        validateLength(request.email, "email", 1, 120)

        // VR-005: email format validation
        validateEmailFormat(request.email)

        logger.info("Creating customer: name=${request.name}, email=${request.email}")

        // Create customer in database
        val customer = customerDao.create(request.name.trim(), request.email.trim().lowercase())

        // Publish create event to Kafka
        kafkaEventService.publishEvent(
            operation = "create",
            customerId = customer.id,
            payload = kafkaEventService.customerToPayload(customer)
        )

        return customer
    }

    /**
     * Get all customers
     */
    fun getAllCustomers(): List<Customer> {
        logger.info("Retrieving all customers")
        return customerDao.findAll()
    }

    /**
     * Get a customer by ID
     *
     * @throws NoSuchElementException if customer not found
     */
    fun getCustomerById(id: Int): Customer {
        logger.info("Retrieving customer: id=$id")
        return customerDao.findById(id)
            ?: throw NoSuchElementException("customer not found")
    }

    /**
     * Update a customer
     *
     * @throws IllegalArgumentException if validation fails
     * @throws NoSuchElementException if customer not found
     */
    fun updateCustomer(id: Int, request: UpdateCustomerRequest): Customer {
        // VR-006: at least one field must be provided for update
        if (request.name == null && request.email == null) {
            throw IllegalArgumentException("at least one field (name or email) must be provided for update")
        }

        // Validate name if provided
        if (request.name != null) {
            validateRequired(request.name, "name")
            validateLength(request.name, "name", 1, 100)
        }

        // Validate email if provided
        if (request.email != null) {
            validateRequired(request.email, "email")
            validateLength(request.email, "email", 1, 120)
            validateEmailFormat(request.email)
        }

        logger.info("Updating customer: id=$id")

        // Update customer in database
        val customer = customerDao.update(
            id = id,
            name = request.name?.trim(),
            email = request.email?.trim()?.lowercase()
        ) ?: throw NoSuchElementException("customer not found")

        // Publish update event to Kafka
        kafkaEventService.publishEvent(
            operation = "update",
            customerId = customer.id,
            payload = kafkaEventService.customerToPayload(customer)
        )

        return customer
    }

    /**
     * Delete a customer
     *
     * @throws NoSuchElementException if customer not found
     */
    fun deleteCustomer(id: Int) {
        logger.info("Deleting customer: id=$id")

        // Attempt to delete
        val deleted = customerDao.delete(id)

        if (!deleted) {
            throw NoSuchElementException("customer not found")
        }

        // Publish delete event to Kafka
        kafkaEventService.publishEvent(
            operation = "delete",
            customerId = id,
            payload = null
        )
    }

    // Validation helper functions

    private fun validateRequired(value: String?, fieldName: String) {
        if (value.isNullOrBlank()) {
            throw IllegalArgumentException("$fieldName is required")
        }
    }

    private fun validateLength(value: String, fieldName: String, minLength: Int, maxLength: Int) {
        val trimmed = value.trim()
        if (trimmed.length < minLength || trimmed.length > maxLength) {
            throw IllegalArgumentException("$fieldName must be between $minLength and $maxLength characters")
        }
    }

    private fun validateEmailFormat(email: String) {
        if (!emailPattern.matches(email.trim())) {
            throw IllegalArgumentException("email format is invalid")
        }
    }
}
