package com.academic.jdbc.dao

import com.academic.jdbc.config.DatabaseConfig
import com.academic.jdbc.model.Customer
import org.slf4j.LoggerFactory
import java.sql.ResultSet
import java.sql.Timestamp
import java.time.Instant

/**
 * Data Access Object for Customer entity
 * Handles all JDBC operations against the Oracle database
 */
class CustomerDao {
    private val logger = LoggerFactory.getLogger(CustomerDao::class.java)
    private val dataSource = DatabaseConfig.getDataSource()

    /**
     * Create a new customer in the database
     *
     * @return The created customer with generated ID
     * @throws Exception if email already exists or database error occurs
     */
    fun create(name: String, email: String): Customer {
        val insertSql = "INSERT INTO customers (name, email) VALUES (?, ?)"
        val selectSql = "SELECT id, name, email, created_at FROM customers WHERE email = ?"

        dataSource.connection.use { conn ->
            try {
                // Insert the customer
                conn.prepareStatement(insertSql).use { stmt ->
                    stmt.setString(1, name)
                    stmt.setString(2, email)
                    stmt.executeUpdate()
                }

                // Retrieve the created customer
                conn.prepareStatement(selectSql).use { stmt ->
                    stmt.setString(1, email)
                    stmt.executeQuery().use { rs ->
                        if (rs.next()) {
                            val customer = mapResultSetToCustomer(rs)
                            logger.info("Customer created successfully: id=${customer.id}, email=$email")
                            return customer
                        }
                        throw IllegalStateException("Failed to retrieve created customer")
                    }
                }
            } catch (e: Exception) {
                logger.error("Error creating customer: ${e.message}")
                // Check if it's a unique constraint violation
                if (e.message?.contains("unique constraint", ignoreCase = true) == true) {
                    throw IllegalArgumentException("email already exists")
                }
                throw e
            }
        }
    }

    /**
     * Find all customers
     *
     * @return List of all customers
     */
    fun findAll(): List<Customer> {
        val sql = "SELECT id, name, email, created_at FROM customers ORDER BY id"

        dataSource.connection.use { conn ->
            conn.prepareStatement(sql).use { stmt ->
                stmt.executeQuery().use { rs ->
                    val customers = mutableListOf<Customer>()
                    while (rs.next()) {
                        customers.add(mapResultSetToCustomer(rs))
                    }
                    logger.info("Retrieved ${customers.size} customers")
                    return customers
                }
            }
        }
    }

    /**
     * Find a customer by ID
     *
     * @return Customer if found, null otherwise
     */
    fun findById(id: Int): Customer? {
        val sql = "SELECT id, name, email, created_at FROM customers WHERE id = ?"

        dataSource.connection.use { conn ->
            conn.prepareStatement(sql).use { stmt ->
                stmt.setInt(1, id)
                stmt.executeQuery().use { rs ->
                    return if (rs.next()) {
                        logger.info("Customer found: id=$id")
                        mapResultSetToCustomer(rs)
                    } else {
                        logger.info("Customer not found: id=$id")
                        null
                    }
                }
            }
        }
    }

    /**
     * Update a customer
     *
     * @return Updated customer if found, null otherwise
     * @throws Exception if email already exists (unique constraint violation)
     */
    fun update(id: Int, name: String?, email: String?): Customer? {
        // First check if customer exists
        val existing = findById(id) ?: return null

        // Build dynamic UPDATE query based on provided fields
        val updates = mutableListOf<String>()
        if (name != null) updates.add("name = ?")
        if (email != null) updates.add("email = ?")

        if (updates.isEmpty()) {
            // No updates provided, return existing customer
            return existing
        }

        val sql = "UPDATE customers SET ${updates.joinToString(", ")} WHERE id = ?"

        dataSource.connection.use { conn ->
            try {
                conn.prepareStatement(sql).use { stmt ->
                    var paramIndex = 1
                    if (name != null) stmt.setString(paramIndex++, name)
                    if (email != null) stmt.setString(paramIndex++, email)
                    stmt.setInt(paramIndex, id)

                    val rowsAffected = stmt.executeUpdate()

                    if (rowsAffected > 0) {
                        logger.info("Customer updated successfully: id=$id")
                        // Fetch and return updated customer
                        return findById(id)
                    }

                    return null
                }
            } catch (e: Exception) {
                logger.error("Error updating customer: ${e.message}")
                // Check if it's a unique constraint violation
                if (e.message?.contains("unique constraint", ignoreCase = true) == true) {
                    throw IllegalArgumentException("email already exists")
                }
                throw e
            }
        }
    }

    /**
     * Delete a customer
     *
     * @return true if customer was deleted, false if not found
     */
    fun delete(id: Int): Boolean {
        val sql = "DELETE FROM customers WHERE id = ?"

        dataSource.connection.use { conn ->
            conn.prepareStatement(sql).use { stmt ->
                stmt.setInt(1, id)
                val rowsAffected = stmt.executeUpdate()

                if (rowsAffected > 0) {
                    logger.info("Customer deleted successfully: id=$id")
                    return true
                }

                logger.info("Customer not found for deletion: id=$id")
                return false
            }
        }
    }

    /**
     * Map a ResultSet row to a Customer object
     */
    private fun mapResultSetToCustomer(rs: ResultSet): Customer {
        return Customer(
            id = rs.getInt("id"),
            name = rs.getString("name"),
            email = rs.getString("email"),
            createdAt = rs.getTimestamp("created_at").toInstant().toString()
        )
    }
}
