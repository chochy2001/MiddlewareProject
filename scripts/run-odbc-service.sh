#!/bin/bash

# Start ODBC SQL Server API Service
# This script starts the FastAPI application

set -e

echo "==========================================="
echo "Starting ODBC SQL Server API Service"
echo "==========================================="
echo ""

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_error() {
    echo -e "${RED}✗ $1${NC}"
}

print_info() {
    echo -e "${YELLOW}ℹ $1${NC}"
}

# Check if we're in the correct directory
if [ ! -d "odbc-sqlserver-api" ]; then
    print_error "This script must be run from the project root directory"
    exit 1
fi

# Change to ODBC service directory
cd odbc-sqlserver-api

# Check if virtual environment exists
if [ ! -d "venv" ]; then
    print_info "Creating virtual environment..."
    python3 -m venv venv
    print_success "Virtual environment created"
fi

# Activate virtual environment
print_info "Activating virtual environment..."
source venv/bin/activate

# Install dependencies
print_info "Installing dependencies..."
pip install -q --upgrade pip
pip install -q -r requirements.txt
print_success "Dependencies installed"

# Check environment configuration
if [ ! -f ".env" ]; then
    print_error ".env file not found!"
    print_info "Please create .env file with required configuration"
    exit 1
fi

# Start the service
echo ""
print_success "Starting ODBC SQL Server API..."
print_info "Service will be available at http://localhost:8082"
print_info "API documentation at http://localhost:8082/docs"
print_info "Press Ctrl+C to stop"
echo ""

# Run the application
python -m app.main
