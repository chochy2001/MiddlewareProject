package com.academic.jdbc.routes

import com.academic.jdbc.model.ApiResponse
import com.academic.jdbc.model.CreateCustomerRequest
import com.academic.jdbc.model.SuccessMessage
import com.academic.jdbc.model.UpdateCustomerRequest
import com.academic.jdbc.service.CustomerService
import io.ktor.http.*
import io.ktor.server.application.*
import io.ktor.server.request.*
import io.ktor.server.response.*
import io.ktor.server.routing.*
import org.slf4j.LoggerFactory

/**
 * Customer API routes
 * Handles all HTTP endpoints for customer CRUD operations
 */
fun Route.customerRoutes() {
    val logger = LoggerFactory.getLogger("CustomerRoutes")
    val customerService = CustomerService()

    route("/customers") {
        // POST /customers - Create a new customer
        post {
            try {
                val request = call.receive<CreateCustomerRequest>()
                val customer = customerService.createCustomer(request)

                call.respond(
                    HttpStatusCode.Created,
                    ApiResponse(success = true, data = customer)
                )
            } catch (e: IllegalArgumentException) {
                // Validation error or email already exists
                logger.warn("Validation error: ${e.message}")
                val statusCode = if (e.message?.contains("already exists") == true) {
                    HttpStatusCode.Conflict
                } else {
                    HttpStatusCode.BadRequest
                }
                call.respond(
                    statusCode,
                    ApiResponse<Nothing>(success = false, error = e.message ?: "Invalid input")
                )
            } catch (e: Exception) {
                logger.error("Error creating customer", e)
                call.respond(
                    HttpStatusCode.InternalServerError,
                    ApiResponse<Nothing>(success = false, error = "Internal server error")
                )
            }
        }

        // GET /customers - List all customers
        get {
            try {
                val customers = customerService.getAllCustomers()
                call.respond(
                    HttpStatusCode.OK,
                    ApiResponse(success = true, data = customers)
                )
            } catch (e: Exception) {
                logger.error("Error retrieving customers", e)
                call.respond(
                    HttpStatusCode.InternalServerError,
                    ApiResponse<Nothing>(success = false, error = "Internal server error")
                )
            }
        }

        // GET /customers/{id} - Get customer by ID
        get("/{id}") {
            try {
                val id = call.parameters["id"]?.toIntOrNull()
                    ?: return@get call.respond(
                        HttpStatusCode.BadRequest,
                        ApiResponse<Nothing>(success = false, error = "Invalid customer ID")
                    )

                val customer = customerService.getCustomerById(id)
                call.respond(
                    HttpStatusCode.OK,
                    ApiResponse(success = true, data = customer)
                )
            } catch (e: NoSuchElementException) {
                logger.warn("Customer not found: ${e.message}")
                call.respond(
                    HttpStatusCode.NotFound,
                    ApiResponse<Nothing>(success = false, error = e.message ?: "customer not found")
                )
            } catch (e: Exception) {
                logger.error("Error retrieving customer", e)
                call.respond(
                    HttpStatusCode.InternalServerError,
                    ApiResponse<Nothing>(success = false, error = "Internal server error")
                )
            }
        }

        // PUT /customers/{id} - Update customer
        put("/{id}") {
            try {
                val id = call.parameters["id"]?.toIntOrNull()
                    ?: return@put call.respond(
                        HttpStatusCode.BadRequest,
                        ApiResponse<Nothing>(success = false, error = "Invalid customer ID")
                    )

                val request = call.receive<UpdateCustomerRequest>()
                val customer = customerService.updateCustomer(id, request)

                call.respond(
                    HttpStatusCode.OK,
                    ApiResponse(success = true, data = customer)
                )
            } catch (e: NoSuchElementException) {
                logger.warn("Customer not found: ${e.message}")
                call.respond(
                    HttpStatusCode.NotFound,
                    ApiResponse<Nothing>(success = false, error = e.message ?: "customer not found")
                )
            } catch (e: IllegalArgumentException) {
                logger.warn("Validation error: ${e.message}")
                val statusCode = if (e.message?.contains("already exists") == true) {
                    HttpStatusCode.Conflict
                } else {
                    HttpStatusCode.BadRequest
                }
                call.respond(
                    statusCode,
                    ApiResponse<Nothing>(success = false, error = e.message ?: "Invalid input")
                )
            } catch (e: Exception) {
                logger.error("Error updating customer", e)
                call.respond(
                    HttpStatusCode.InternalServerError,
                    ApiResponse<Nothing>(success = false, error = "Internal server error")
                )
            }
        }

        // DELETE /customers/{id} - Delete customer
        delete("/{id}") {
            try {
                val id = call.parameters["id"]?.toIntOrNull()
                    ?: return@delete call.respond(
                        HttpStatusCode.BadRequest,
                        ApiResponse<Nothing>(success = false, error = "Invalid customer ID")
                    )

                customerService.deleteCustomer(id)

                call.respond(
                    HttpStatusCode.OK,
                    ApiResponse(
                        success = true,
                        data = SuccessMessage("customer deleted successfully")
                    )
                )
            } catch (e: NoSuchElementException) {
                logger.warn("Customer not found: ${e.message}")
                call.respond(
                    HttpStatusCode.NotFound,
                    ApiResponse<Nothing>(success = false, error = e.message ?: "customer not found")
                )
            } catch (e: Exception) {
                logger.error("Error deleting customer", e)
                call.respond(
                    HttpStatusCode.InternalServerError,
                    ApiResponse<Nothing>(success = false, error = "Internal server error")
                )
            }
        }
    }
}
