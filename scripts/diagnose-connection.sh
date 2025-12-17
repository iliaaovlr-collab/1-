#!/bin/bash

# 1C:Enterprise Connection Diagnostics Script
# This script helps diagnose connection issues to 1C:Enterprise server

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Default values
SERVER_HOST="${1:-localhost}"
SERVER_PORT="${2:-1540}"

echo "======================================"
echo "1C:Enterprise Connection Diagnostics"
echo "======================================"
echo ""
echo "Target: ${SERVER_HOST}:${SERVER_PORT}"
echo "Time: $(date)"
echo ""

# Function to print status
print_status() {
    local status=$1
    local message=$2

    if [ "$status" == "OK" ]; then
        echo -e "[${GREEN}✓${NC}] ${message}"
    elif [ "$status" == "WARN" ]; then
        echo -e "[${YELLOW}!${NC}] ${message}"
    else
        echo -e "[${RED}✗${NC}] ${message}"
    fi
}

# 1. Check if host is reachable
echo "1. Checking host reachability..."
if ping -c 3 -W 3 "${SERVER_HOST}" > /dev/null 2>&1; then
    print_status "OK" "Host ${SERVER_HOST} is reachable"
else
    print_status "FAIL" "Host ${SERVER_HOST} is NOT reachable"
    echo "   Possible causes:"
    echo "   - Network is down"
    echo "   - Incorrect IP address"
    echo "   - Firewall blocking ICMP"
    echo "   - Host is offline"
fi
echo ""

# 2. Check DNS resolution
echo "2. Checking DNS resolution..."
if [ "$SERVER_HOST" != "localhost" ] && [ "$SERVER_HOST" != "127.0.0.1" ]; then
    if nslookup "${SERVER_HOST}" > /dev/null 2>&1; then
        IP=$(nslookup "${SERVER_HOST}" | grep "Address:" | tail -1 | awk '{print $2}')
        print_status "OK" "DNS resolves to: ${IP}"
    else
        print_status "FAIL" "Cannot resolve ${SERVER_HOST}"
        echo "   Possible causes:"
        echo "   - DNS server issue"
        echo "   - Incorrect hostname"
        echo "   - Network configuration problem"
    fi
else
    print_status "OK" "Using localhost/loopback"
fi
echo ""

# 3. Check port connectivity
echo "3. Checking port connectivity..."
if command -v nc > /dev/null 2>&1; then
    if nc -zv -w 5 "${SERVER_HOST}" "${SERVER_PORT}" 2>&1 | grep -q "succeeded"; then
        print_status "OK" "Port ${SERVER_PORT} is open and accepting connections"
    else
        print_status "FAIL" "Cannot connect to port ${SERVER_PORT}"
        echo "   Possible causes:"
        echo "   - 1C server is not running"
        echo "   - Firewall blocking port ${SERVER_PORT}"
        echo "   - Server listening on different port"
        echo "   - Network routing issue"
    fi
else
    print_status "WARN" "netcat (nc) not available, skipping port check"
    echo "   Install with: sudo apt-get install netcat"
fi
echo ""

# 4. Check if port is listening locally (if localhost)
echo "4. Checking local listening ports..."
if [ "$SERVER_HOST" == "localhost" ] || [ "$SERVER_HOST" == "127.0.0.1" ]; then
    if command -v netstat > /dev/null 2>&1; then
        if netstat -tuln | grep -q ":${SERVER_PORT}"; then
            print_status "OK" "Port ${SERVER_PORT} is listening locally"
            netstat -tuln | grep ":${SERVER_PORT}"
        else
            print_status "FAIL" "Port ${SERVER_PORT} is NOT listening locally"
            echo "   The 1C server may not be running"
        fi
    elif command -v ss > /dev/null 2>&1; then
        if ss -tuln | grep -q ":${SERVER_PORT}"; then
            print_status "OK" "Port ${SERVER_PORT} is listening locally"
            ss -tuln | grep ":${SERVER_PORT}"
        else
            print_status "FAIL" "Port ${SERVER_PORT} is NOT listening locally"
            echo "   The 1C server may not be running"
        fi
    else
        print_status "WARN" "netstat/ss not available"
    fi
else
    print_status "OK" "Remote host, skipping local port check"
fi
echo ""

# 5. Check Docker containers (if applicable)
echo "5. Checking Docker containers..."
if command -v docker > /dev/null 2>&1; then
    if docker ps | grep -q "1c-enterprise-server"; then
        print_status "OK" "1C Docker container is running"
        docker ps | grep "1c-enterprise-server"
    else
        if docker ps -a | grep -q "1c-enterprise-server"; then
            print_status "FAIL" "1C Docker container exists but is NOT running"
            echo "   Start with: docker-compose up -d"
        else
            print_status "WARN" "1C Docker container not found"
            echo "   This may be a native installation"
        fi
    fi
else
    print_status "OK" "Docker not installed (possibly native installation)"
fi
echo ""

# 6. Check firewall status
echo "6. Checking firewall..."
if command -v ufw > /dev/null 2>&1; then
    UFW_STATUS=$(sudo ufw status 2>/dev/null | grep -i "Status:" | awk '{print $2}')
    if [ "$UFW_STATUS" == "active" ]; then
        print_status "WARN" "UFW firewall is active"
        if sudo ufw status | grep -q "${SERVER_PORT}"; then
            print_status "OK" "Port ${SERVER_PORT} is allowed in firewall"
        else
            print_status "FAIL" "Port ${SERVER_PORT} is NOT allowed in firewall"
            echo "   Add rule with: sudo ufw allow ${SERVER_PORT}/tcp"
        fi
    else
        print_status "OK" "UFW firewall is inactive"
    fi
else
    print_status "OK" "UFW not installed"
fi
echo ""

# 7. Check system service (native installation)
echo "7. Checking 1C system service..."
if systemctl list-units --all | grep -q "srv1cv8"; then
    SERVICE_NAME=$(systemctl list-units --all | grep "srv1cv8" | awk '{print $1}' | head -1)
    if systemctl is-active "${SERVICE_NAME}" > /dev/null 2>&1; then
        print_status "OK" "1C service is running: ${SERVICE_NAME}"
    else
        print_status "FAIL" "1C service is NOT running: ${SERVICE_NAME}"
        echo "   Start with: sudo systemctl start ${SERVICE_NAME}"
    fi
else
    print_status "WARN" "No 1C system service found (possibly Docker installation)"
fi
echo ""

# 8. Summary and recommendations
echo "======================================"
echo "Summary and Recommendations"
echo "======================================"
echo ""

# Determine likely issue
if ! ping -c 1 -W 2 "${SERVER_HOST}" > /dev/null 2>&1; then
    echo "CRITICAL: Host is not reachable"
    echo ""
    echo "Actions to take:"
    echo "1. Verify the server IP address: ${SERVER_HOST}"
    echo "2. Check network connectivity"
    echo "3. Ensure the server is powered on"
    echo "4. Check network cables and switches"
elif ! (command -v nc > /dev/null 2>&1 && nc -zv -w 5 "${SERVER_HOST}" "${SERVER_PORT}" 2>&1 | grep -q "succeeded"); then
    echo "CRITICAL: Port is not accessible"
    echo ""
    echo "Actions to take:"
    echo "1. Start 1C server:"
    echo "   - Docker: ./scripts/start.sh"
    echo "   - Native: sudo systemctl start srv1cv8-8.3@default"
    echo "2. Check firewall rules:"
    echo "   sudo ufw allow ${SERVER_PORT}/tcp"
    echo "3. Verify server is listening on correct port"
else
    echo "Network connectivity appears OK"
    echo ""
    echo "If you still experience connection issues:"
    echo "1. Check 1C server logs"
    echo "2. Verify infobase exists and is accessible"
    echo "3. Check authentication credentials"
    echo "4. Try connecting from a different client"
fi

echo ""
echo "For more help, see:"
echo "- README.md - Full documentation"
echo "- QUICKSTART.md - Quick setup guide"
echo "- ./scripts/retry-connection.sh - Retry connection with backoff"
echo ""
