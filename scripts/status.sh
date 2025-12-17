#!/bin/bash

# Check status of 1C:Enterprise services

echo "========================================="
echo "1C:Enterprise Status Check"
echo "========================================="
echo ""

# Check if Docker is being used
if docker ps &> /dev/null; then
    echo "Docker Services:"
    echo "----------------"
    docker-compose ps 2>/dev/null || echo "No docker-compose services found"
    echo ""

    if docker ps | grep -q "1c-enterprise-server"; then
        echo "1C Server Container: RUNNING"
        echo "Logs (last 10 lines):"
        docker logs --tail 10 1c-enterprise-server 2>/dev/null
    else
        echo "1C Server Container: NOT RUNNING"
    fi
    echo ""

    if docker ps | grep -q "1c-postgres"; then
        echo "PostgreSQL Container: RUNNING"
    else
        echo "PostgreSQL Container: NOT RUNNING"
    fi
    echo ""
fi

# Check native installation
echo "Native Installation:"
echo "--------------------"

if command -v systemctl &> /dev/null; then
    # Check 1C service
    if systemctl list-units --all | grep -q "srv1cv8"; then
        systemctl status srv1cv8* --no-pager | head -20
    else
        echo "1C service not found (not installed or not configured)"
    fi
    echo ""

    # Check PostgreSQL
    if systemctl is-active --quiet postgresql; then
        echo "PostgreSQL Service: RUNNING"
    else
        echo "PostgreSQL Service: NOT RUNNING"
    fi
else
    echo "systemctl not available"
fi

echo ""
echo "Port Status:"
echo "------------"
if command -v netstat &> /dev/null; then
    netstat -tlnp 2>/dev/null | grep -E ":(1540|1541|5432|80|443)" || echo "No relevant ports listening"
elif command -v ss &> /dev/null; then
    ss -tlnp 2>/dev/null | grep -E ":(1540|1541|5432|80|443)" || echo "No relevant ports listening"
else
    echo "netstat/ss not available"
fi

echo ""
echo "========================================="
