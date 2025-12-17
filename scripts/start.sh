#!/bin/bash

# Start 1C:Enterprise with Docker Compose

echo "Starting 1C:Enterprise services..."
echo ""

# Check if Docker is installed
if ! command -v docker &> /dev/null; then
    echo "Error: Docker is not installed"
    echo "Please install Docker first: https://docs.docker.com/get-docker/"
    exit 1
fi

# Check if Docker Compose is installed
if ! command -v docker-compose &> /dev/null && ! docker compose version &> /dev/null; then
    echo "Error: Docker Compose is not installed"
    echo "Please install Docker Compose first"
    exit 1
fi

# Check if .env file exists, if not copy from example
if [ ! -f .env ]; then
    echo "Creating .env file from .env.example..."
    cp .env.example .env
    echo "Please review and update .env file with your settings"
fi

# Start services
echo "Starting Docker containers..."
docker-compose up -d

echo ""
echo "Services started successfully!"
echo ""
echo "Access points:"
echo "- 1C:Enterprise Server: localhost:1540"
echo "- PostgreSQL: localhost:5432"
echo "- Web Interface: http://localhost"
echo ""
echo "To view logs:"
echo "  docker-compose logs -f"
echo ""
echo "To stop services:"
echo "  docker-compose down"
echo ""
