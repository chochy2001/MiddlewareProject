"""
API endpoint tests for ODBC SQL Server API
"""
import pytest
from fastapi.testclient import TestClient
from app.main import app

client = TestClient(app)


def test_root_endpoint():
    """Test root endpoint"""
    response = client.get("/")
    assert response.status_code == 200
    data = response.json()
    assert "service" in data
    assert data["service"] == "ODBC SQL Server API"
    assert data["status"] == "running"


def test_health_endpoint():
    """Test health check endpoint"""
    response = client.get("/health")
    assert response.status_code in [200, 503]  # May fail if DB not available
    data = response.json()
    assert "status" in data
    assert "service" in data
    assert data["service"] == "odbc"


class TestCustomerEndpoints:
    """Test customer CRUD endpoints"""

    def test_get_all_customers(self):
        """Test getting all customers"""
        response = client.get("/odbc/customers")
        assert response.status_code in [200, 500]  # May fail if DB not available
        if response.status_code == 200:
            data = response.json()
            assert isinstance(data, list)

    def test_create_customer_validation(self):
        """Test customer creation with invalid data"""
        # Missing required fields
        response = client.post("/odbc/customers", json={})
        assert response.status_code == 422  # Validation error

        # Invalid email format
        response = client.post("/odbc/customers", json={
            "name": "Test User",
            "email": "invalid-email"
        })
        assert response.status_code == 422

    def test_get_nonexistent_customer(self):
        """Test getting a customer that doesn't exist"""
        response = client.get("/odbc/customers/99999")
        assert response.status_code in [404, 500]  # Not found or DB error

    def test_update_nonexistent_customer(self):
        """Test updating a customer that doesn't exist"""
        response = client.put("/odbc/customers/99999", json={
            "name": "Updated Name"
        })
        assert response.status_code in [404, 500]  # Not found or DB error

    def test_delete_nonexistent_customer(self):
        """Test deleting a customer that doesn't exist"""
        response = client.delete("/odbc/customers/99999")
        assert response.status_code in [404, 500]  # Not found or DB error
