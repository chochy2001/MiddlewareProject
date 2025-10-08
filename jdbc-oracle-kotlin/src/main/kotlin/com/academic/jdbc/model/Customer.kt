package com.academic.jdbc.model

import kotlinx.serialization.Serializable
import java.time.Instant

/**
 * Customer entity representing a customer record in the Oracle database
 */
@Serializable
data class Customer(
    val id: Int,
    val name: String,
    val email: String,
    val createdAt: String
)

/**
 * Request model for creating a new customer
 */
@Serializable
data class CreateCustomerRequest(
    val name: String,
    val email: String
)

/**
 * Request model for updating an existing customer
 */
@Serializable
data class UpdateCustomerRequest(
    val name: String? = null,
    val email: String? = null
)

/**
 * Standard API response wrapper
 */
@Serializable
data class ApiResponse<T>(
    val success: Boolean,
    val data: T? = null,
    val error: String? = null
)

/**
 * Success message response
 */
@Serializable
data class SuccessMessage(
    val message: String
)
