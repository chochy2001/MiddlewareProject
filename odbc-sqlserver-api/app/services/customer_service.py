"""
Customer service for database operations
"""
import logging
from typing import List, Optional
from datetime import datetime
import pyodbc

from app.config.database import DatabaseConfig
from app.models.customer import Customer, CustomerCreate, CustomerUpdate

logger = logging.getLogger(__name__)


class CustomerService:
    """Service for managing customer database operations"""

    @staticmethod
    def get_all_customers() -> List[Customer]:
        """Retrieve all customers from database"""
        try:
            conn = DatabaseConfig.get_connection()
            cursor = conn.cursor()

            query = "SELECT id, name, email, created_at FROM dbo.customers ORDER BY id"
            cursor.execute(query)

            customers = []
            for row in cursor.fetchall():
                customer = Customer(
                    id=row.id,
                    name=row.name,
                    email=row.email,
                    created_at=row.created_at
                )
                customers.append(customer)

            cursor.close()
            logger.info(f"Retrieved {len(customers)} customers")
            return customers

        except Exception as e:
            logger.error(f"Error retrieving customers: {e}")
            raise

    @staticmethod
    def get_customer_by_id(customer_id: int) -> Optional[Customer]:
        """Retrieve a customer by ID"""
        try:
            conn = DatabaseConfig.get_connection()
            cursor = conn.cursor()

            query = "SELECT id, name, email, created_at FROM dbo.customers WHERE id = ?"
            cursor.execute(query, customer_id)

            row = cursor.fetchone()
            cursor.close()

            if row:
                customer = Customer(
                    id=row.id,
                    name=row.name,
                    email=row.email,
                    created_at=row.created_at
                )
                logger.info(f"Retrieved customer with ID: {customer_id}")
                return customer

            logger.warning(f"Customer with ID {customer_id} not found")
            return None

        except Exception as e:
            logger.error(f"Error retrieving customer {customer_id}: {e}")
            raise

    @staticmethod
    def create_customer(customer_data: CustomerCreate) -> Customer:
        """Create a new customer"""
        try:
            conn = DatabaseConfig.get_connection()
            cursor = conn.cursor()

            query = """
                INSERT INTO dbo.customers (name, email)
                OUTPUT INSERTED.id, INSERTED.name, INSERTED.email, INSERTED.created_at
                VALUES (?, ?)
            """

            cursor.execute(query, customer_data.name, customer_data.email)
            row = cursor.fetchone()

            conn.commit()
            cursor.close()

            customer = Customer(
                id=row.id,
                name=row.name,
                email=row.email,
                created_at=row.created_at
            )

            logger.info(f"Created customer with ID: {customer.id}")
            return customer

        except pyodbc.IntegrityError as e:
            logger.error(f"Integrity error creating customer: {e}")
            raise ValueError("Email already exists")
        except Exception as e:
            logger.error(f"Error creating customer: {e}")
            raise

    @staticmethod
    def update_customer(customer_id: int, customer_data: CustomerUpdate) -> Optional[Customer]:
        """Update an existing customer"""
        try:
            conn = DatabaseConfig.get_connection()
            cursor = conn.cursor()

            # Build dynamic update query based on provided fields
            update_fields = []
            params = []

            if customer_data.name is not None:
                update_fields.append("name = ?")
                params.append(customer_data.name)

            if customer_data.email is not None:
                update_fields.append("email = ?")
                params.append(customer_data.email)

            if not update_fields:
                logger.warning("No fields to update")
                return CustomerService.get_customer_by_id(customer_id)

            params.append(customer_id)

            query = f"""
                UPDATE dbo.customers
                SET {', '.join(update_fields)}
                OUTPUT INSERTED.id, INSERTED.name, INSERTED.email, INSERTED.created_at
                WHERE id = ?
            """

            cursor.execute(query, *params)
            row = cursor.fetchone()

            if row:
                conn.commit()
                cursor.close()

                customer = Customer(
                    id=row.id,
                    name=row.name,
                    email=row.email,
                    created_at=row.created_at
                )

                logger.info(f"Updated customer with ID: {customer_id}")
                return customer

            cursor.close()
            logger.warning(f"Customer with ID {customer_id} not found for update")
            return None

        except pyodbc.IntegrityError as e:
            logger.error(f"Integrity error updating customer: {e}")
            raise ValueError("Email already exists")
        except Exception as e:
            logger.error(f"Error updating customer {customer_id}: {e}")
            raise

    @staticmethod
    def delete_customer(customer_id: int) -> bool:
        """Delete a customer"""
        try:
            conn = DatabaseConfig.get_connection()
            cursor = conn.cursor()

            query = "DELETE FROM dbo.customers WHERE id = ?"
            cursor.execute(query, customer_id)

            rows_affected = cursor.rowcount
            conn.commit()
            cursor.close()

            if rows_affected > 0:
                logger.info(f"Deleted customer with ID: {customer_id}")
                return True

            logger.warning(f"Customer with ID {customer_id} not found for deletion")
            return False

        except Exception as e:
            logger.error(f"Error deleting customer {customer_id}: {e}")
            raise
