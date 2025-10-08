"""
Customer routes for ODBC SQL Server API
"""
import logging
from fastapi import APIRouter, HTTPException, status
from typing import List

from app.models.customer import Customer, CustomerCreate, CustomerUpdate
from app.services.customer_service import CustomerService
from app.services.kafka_service import KafkaService

logger = logging.getLogger(__name__)

router = APIRouter(prefix="/odbc/customers", tags=["customers"])


@router.get("", response_model=List[Customer])
async def get_all_customers():
    """
    Retrieve all customers

    Returns:
        List[Customer]: List of all customers
    """
    try:
        customers = CustomerService.get_all_customers()
        return customers
    except Exception as e:
        logger.error(f"Error retrieving customers: {e}")
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Failed to retrieve customers"
        )


@router.get("/{customer_id}", response_model=Customer)
async def get_customer(customer_id: int):
    """
    Retrieve a customer by ID

    Args:
        customer_id: Customer ID

    Returns:
        Customer: Customer details

    Raises:
        HTTPException: If customer not found
    """
    try:
        customer = CustomerService.get_customer_by_id(customer_id)

        if customer is None:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail=f"Customer with ID {customer_id} not found"
            )

        return customer
    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"Error retrieving customer {customer_id}: {e}")
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Failed to retrieve customer"
        )


@router.post("", response_model=Customer, status_code=status.HTTP_201_CREATED)
async def create_customer(customer_data: CustomerCreate):
    """
    Create a new customer

    Args:
        customer_data: Customer data

    Returns:
        Customer: Created customer

    Raises:
        HTTPException: If email already exists or creation fails
    """
    try:
        customer = CustomerService.create_customer(customer_data)

        # Publish event to Kafka
        KafkaService.publish_customer_created(customer)

        return customer
    except ValueError as e:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail=str(e)
        )
    except Exception as e:
        logger.error(f"Error creating customer: {e}")
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Failed to create customer"
        )


@router.put("/{customer_id}", response_model=Customer)
async def update_customer(customer_id: int, customer_data: CustomerUpdate):
    """
    Update an existing customer

    Args:
        customer_id: Customer ID
        customer_data: Updated customer data

    Returns:
        Customer: Updated customer

    Raises:
        HTTPException: If customer not found or update fails
    """
    try:
        customer = CustomerService.update_customer(customer_id, customer_data)

        if customer is None:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail=f"Customer with ID {customer_id} not found"
            )

        # Publish event to Kafka
        KafkaService.publish_customer_updated(customer)

        return customer
    except HTTPException:
        raise
    except ValueError as e:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail=str(e)
        )
    except Exception as e:
        logger.error(f"Error updating customer {customer_id}: {e}")
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Failed to update customer"
        )


@router.delete("/{customer_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_customer(customer_id: int):
    """
    Delete a customer

    Args:
        customer_id: Customer ID

    Raises:
        HTTPException: If customer not found or deletion fails
    """
    try:
        success = CustomerService.delete_customer(customer_id)

        if not success:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail=f"Customer with ID {customer_id} not found"
            )

        # Publish event to Kafka
        KafkaService.publish_customer_deleted(customer_id)

    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"Error deleting customer {customer_id}: {e}")
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Failed to delete customer"
        )
