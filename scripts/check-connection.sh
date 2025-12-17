#!/bin/bash

# Script to check 1C:Enterprise server connectivity
# Скрипт для проверки подключения к серверу 1С

echo "=================================================="
echo "1C:Enterprise Connection Check"
echo "Проверка подключения к серверу 1С"
echo "=================================================="
echo ""

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

print_ok() {
    echo -e "${GREEN}✓${NC} $1"
}

print_fail() {
    echo -e "${RED}✗${NC} $1"
}

print_info() {
    echo -e "${YELLOW}ℹ${NC} $1"
}

# Get server IP
SERVER_IP=$(hostname -I | awk '{print $1}')
echo "Server IP: $SERVER_IP"
echo ""

# Check 1: Docker
echo "1. Checking Docker..."
if command -v docker &> /dev/null; then
    if docker ps &> /dev/null; then
        print_ok "Docker is running"
    else
        print_fail "Docker is not running"
    fi
else
    print_fail "Docker is not installed"
fi

# Check 2: Docker Compose services
echo ""
echo "2. Checking Docker Compose services..."
if docker compose ps --format json &> /dev/null; then
    # Check 1C server
    if docker compose ps | grep -q "1c-enterprise-server.*Up"; then
        print_ok "1C:Enterprise server is running"
    else
        print_fail "1C:Enterprise server is not running"
    fi

    # Check PostgreSQL
    if docker compose ps | grep -q "1c-postgres.*Up"; then
        print_ok "PostgreSQL is running"
    else
        print_fail "PostgreSQL is not running"
    fi

    # Check Web server
    if docker compose ps | grep -q "1c-web.*Up"; then
        print_ok "Web server is running"
    else
        print_info "Web server is not running (optional)"
    fi
else
    print_fail "Docker Compose services not found"
fi

# Check 3: Listening ports
echo ""
echo "3. Checking listening ports..."

check_port() {
    local port=$1
    local name=$2
    if netstat -tlnp 2>/dev/null | grep -q ":$port " || ss -tlnp 2>/dev/null | grep -q ":$port "; then
        print_ok "$name (port $port) is listening"
        return 0
    else
        print_fail "$name (port $port) is not listening"
        return 1
    fi
}

check_port 1540 "1C Server"
check_port 1541 "1C Agent"
check_port 5432 "PostgreSQL"
check_port 80 "Web Server"

# Check 4: Firewall
echo ""
echo "4. Checking firewall..."
if command -v ufw &> /dev/null; then
    if ufw status | grep -q "Status: active"; then
        print_info "UFW is active"
        if ufw status | grep -q "1540"; then
            print_ok "Port 1540 is allowed"
        else
            print_fail "Port 1540 is not allowed in firewall"
        fi
    else
        print_info "UFW is inactive"
    fi
else
    print_info "UFW not found, check firewall manually"
fi

# Check 5: Infobases
echo ""
echo "5. Checking infobases..."
if [ -d "bases" ]; then
    BASES=$(find bases -mindepth 1 -maxdepth 1 -type d 2>/dev/null)
    if [ -n "$BASES" ]; then
        print_ok "Found infobases:"
        echo "$BASES" | while read base; do
            echo "   - $(basename $base)"
        done
    else
        print_info "No infobases found in bases/ directory"
        echo "   Create one with: ./scripts/create-infobase.sh mybase"
    fi
else
    print_fail "bases/ directory not found"
fi

# Summary
echo ""
echo "=================================================="
echo "Connection Information / Информация для подключения"
echo "=================================================="
echo ""
echo "From your computer / С вашего компьютера:"
echo ""
echo "Thick Client (Толстый клиент):"
echo "  Server: $SERVER_IP:1540"
echo "  Ref: [your_infobase_name]"
echo ""
echo "Web Client (Веб-клиент):"
echo "  URL: http://$SERVER_IP/[your_infobase_name]"
echo ""
echo "Connection String / Строка подключения:"
echo "  Srvr=\"$SERVER_IP:1540\";Ref=\"[your_infobase_name]\""
echo ""
echo "=================================================="
echo ""
echo "To test connection from your computer:"
echo "Для проверки подключения с вашего компьютера:"
echo ""
echo "  Windows PowerShell:"
echo "    Test-NetConnection -ComputerName $SERVER_IP -Port 1540"
echo ""
echo "  Linux/macOS:"
echo "    nc -zv $SERVER_IP 1540"
echo "    telnet $SERVER_IP 1540"
echo ""
echo "See CONNECTION_GUIDE.md for detailed setup instructions"
echo "См. CONNECTION_GUIDE.md для подробных инструкций"
