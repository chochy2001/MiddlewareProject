"""
Customer model for ODBC SQL Server API
"""
from datetime import datetime
from typing import Optional
from pydantic import BaseModel, EmailStr, Field


class CustomerBase(BaseModel):
    """Base customer model with common fields"""
    name: str = Field(..., min_length=1, max_length=100, description="Customer full name")
    email: EmailStr = Field(..., max_length=120, description="Customer email address")


class CustomerCreate(CustomerBase):
    """Model for creating a new customer"""
    pass


class CustomerUpdate(BaseModel):
    """Model for updating an existing customer"""
    name: Optional[str] = Field(None, min_length=1, max_length=100, description="Customer full name")
    email: Optional[EmailStr] = Field(None, max_length=120, description="Customer email address")


class Customer(CustomerBase):
    """Customer model with all fields including database-generated ones"""
    id: int = Field(..., description="Customer unique identifier")
    created_at: datetime = Field(..., description="Timestamp when customer was created")

    class Config:
        from_attributes = True


class CustomerEvent(BaseModel):
    """Model for Kafka events"""
    event_type: str = Field(..., description="Type of event: CREATE, UPDATE, DELETE")
    customer_id: Optional[int] = Field(None, description="Customer ID")
    customer_data: Optional[dict] = Field(None, description="Customer data")
    timestamp: datetime = Field(default_factory=datetime.utcnow, description="Event timestamp")
    source: str = Field(default="odbc-service", description="Event source")
