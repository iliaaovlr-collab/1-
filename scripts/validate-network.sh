#!/bin/bash

# 1C:Enterprise Network Validation Script
# Validates network connectivity and requirements

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Default configuration
SERVER_HOST="${1:-localhost}"
SERVER_PORT="${2:-1540}"
AGENT_PORT="${AGENT_PORT:-1541}"
POSTGRES_HOST="${POSTGRES_HOST:-localhost}"
POSTGRES_PORT="${POSTGRES_PORT:-5432}"

echo "========================================="
echo "1C:Enterprise Network Validation"
echo "========================================="
echo ""
echo "Checking network connectivity and configuration..."
echo ""

# Track overall status
all_passed=true

# Function to print test result
print_result() {
    local status=$1
    local test_name=$2
    local details=$3

    if [ "$status" == "PASS" ]; then
        echo -e "${GREEN}✓ PASS${NC} - ${test_name}"
    elif [ "$status" == "WARN" ]; then
        echo -e "${YELLOW}⚠ WARN${NC} - ${test_name}"
    else
        echo -e "${RED}✗ FAIL${NC} - ${test_name}"
        all_passed=false
    fi

    if [ ! -z "$details" ]; then
        echo "         ${details}"
    fi
    echo ""
}

# Test 1: Check required tools
echo "Test 1: Checking required network tools..."
if command -v ping > /dev/null 2>&1; then
    print_result "PASS" "ping is available"
else
    print_result "WARN" "ping is not available" "Install with: sudo apt-get install iputils-ping"
fi

if command -v nc > /dev/null 2>&1; then
    print_result "PASS" "netcat (nc) is available"
else
    print_result "WARN" "netcat is not available" "Install with: sudo apt-get install netcat"
fi

if command -v netstat > /dev/null 2>&1 || command -v ss > /dev/null 2>&1; then
    print_result "PASS" "netstat/ss is available"
else
    print_result "WARN" "netstat/ss not available" "Install with: sudo apt-get install net-tools"
fi

# Test 2: Check localhost connectivity
echo "Test 2: Checking localhost connectivity..."
if ping -c 2 -W 2 localhost > /dev/null 2>&1; then
    print_result "PASS" "Localhost (127.0.0.1) is reachable"
else
    print_result "FAIL" "Localhost is NOT reachable" "Check network configuration"
fi

# Test 3: Check server host connectivity
if [ "$SERVER_HOST" != "localhost" ] && [ "$SERVER_HOST" != "127.0.0.1" ]; then
    echo "Test 3: Checking server host connectivity..."
    if ping -c 2 -W 3 "${SERVER_HOST}" > /dev/null 2>&1; then
        print_result "PASS" "Server host ${SERVER_HOST} is reachable"
    else
        print_result "FAIL" "Server host ${SERVER_HOST} is NOT reachable" "Verify IP address and network connectivity"
    fi
else
    echo "Test 3: Server host is localhost (skipped)"
    print_result "PASS" "Using localhost"
fi

# Test 4: Check DNS resolution
if [ "$SERVER_HOST" != "localhost" ] && [ "$SERVER_HOST" != "127.0.0.1" ]; then
    echo "Test 4: Checking DNS resolution..."
    # Check if it's an IP address or hostname
    if [[ $SERVER_HOST =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
        print_result "PASS" "Using IP address (DNS not needed)"
    else
        if command -v nslookup > /dev/null 2>&1; then
            if nslookup "${SERVER_HOST}" > /dev/null 2>&1; then
                IP=$(nslookup "${SERVER_HOST}" | grep "Address:" | tail -1 | awk '{print $2}')
                print_result "PASS" "DNS resolves ${SERVER_HOST} to ${IP}"
            else
                print_result "FAIL" "Cannot resolve ${SERVER_HOST}" "Check DNS configuration"
            fi
        else
            print_result "WARN" "nslookup not available" "Install with: sudo apt-get install dnsutils"
        fi
    fi
else
    echo "Test 4: DNS resolution (skipped for localhost)"
    print_result "PASS" "Using localhost"
fi

# Test 5: Check 1C server port
echo "Test 5: Checking 1C server port (${SERVER_PORT})..."
if command -v nc > /dev/null 2>&1; then
    if nc -zv -w 5 "${SERVER_HOST}" "${SERVER_PORT}" 2>&1 | grep -q "succeeded"; then
        print_result "PASS" "Port ${SERVER_PORT} is open and accepting connections"
    else
        print_result "FAIL" "Port ${SERVER_PORT} is not accessible" "Server may not be running"
    fi
else
    print_result "WARN" "Cannot check port (nc not available)"
fi

# Test 6: Check 1C agent port
echo "Test 6: Checking 1C agent port (${AGENT_PORT})..."
if command -v nc > /dev/null 2>&1; then
    if nc -zv -w 5 "${SERVER_HOST}" "${AGENT_PORT}" 2>&1 | grep -q "succeeded"; then
        print_result "PASS" "Agent port ${AGENT_PORT} is open"
    else
        print_result "WARN" "Agent port ${AGENT_PORT} is not accessible" "May be normal if server not configured"
    fi
else
    print_result "WARN" "Cannot check port (nc not available)"
fi

# Test 7: Check PostgreSQL connectivity
echo "Test 7: Checking PostgreSQL connectivity..."
if command -v nc > /dev/null 2>&1; then
    if nc -zv -w 5 "${POSTGRES_HOST}" "${POSTGRES_PORT}" 2>&1 | grep -q "succeeded"; then
        print_result "PASS" "PostgreSQL port ${POSTGRES_PORT} is accessible"
    else
        print_result "WARN" "PostgreSQL port ${POSTGRES_PORT} not accessible" "Database may not be configured"
    fi
else
    print_result "WARN" "Cannot check port (nc not available)"
fi

# Test 8: Check firewall status
echo "Test 8: Checking firewall configuration..."
if command -v ufw > /dev/null 2>&1; then
    UFW_STATUS=$(sudo ufw status 2>/dev/null | grep -i "Status:" | awk '{print $2}')
    if [ "$UFW_STATUS" == "active" ]; then
        if sudo ufw status | grep -q "${SERVER_PORT}"; then
            print_result "PASS" "Firewall allows port ${SERVER_PORT}"
        else
            print_result "WARN" "Firewall does not explicitly allow port ${SERVER_PORT}" "Add with: sudo ufw allow ${SERVER_PORT}/tcp"
        fi
    else
        print_result "PASS" "Firewall is inactive"
    fi
else
    print_result "PASS" "UFW not installed (firewall may not be enabled)"
fi

# Test 9: Check routing table
echo "Test 9: Checking routing table..."
if command -v ip > /dev/null 2>&1; then
    if ip route show | grep -q "default"; then
        print_result "PASS" "Default route exists"
    else
        print_result "WARN" "No default route found" "May affect external connectivity"
    fi
else
    print_result "WARN" "ip command not available"
fi

# Test 10: Check network interfaces
echo "Test 10: Checking network interfaces..."
if command -v ip > /dev/null 2>&1; then
    UP_INTERFACES=$(ip link show | grep -c "state UP")
    if [ $UP_INTERFACES -gt 0 ]; then
        print_result "PASS" "${UP_INTERFACES} network interface(s) are up"
    else
        print_result "FAIL" "No network interfaces are up" "Check network configuration"
    fi
else
    print_result "WARN" "Cannot check interfaces (ip not available)"
fi

# Test 11: Check port conflicts
echo "Test 11: Checking for port conflicts..."
if command -v netstat > /dev/null 2>&1; then
    LISTENING=$(netstat -tuln 2>/dev/null | grep -c ":${SERVER_PORT}")
    if [ $LISTENING -gt 1 ]; then
        print_result "WARN" "Multiple processes listening on port ${SERVER_PORT}" "May cause conflicts"
    elif [ $LISTENING -eq 1 ]; then
        print_result "PASS" "Port ${SERVER_PORT} has one listener"
    else
        print_result "WARN" "No process listening on port ${SERVER_PORT}" "Server may not be running"
    fi
elif command -v ss > /dev/null 2>&1; then
    LISTENING=$(ss -tuln 2>/dev/null | grep -c ":${SERVER_PORT}")
    if [ $LISTENING -gt 1 ]; then
        print_result "WARN" "Multiple processes listening on port ${SERVER_PORT}" "May cause conflicts"
    elif [ $LISTENING -eq 1 ]; then
        print_result "PASS" "Port ${SERVER_PORT} has one listener"
    else
        print_result "WARN" "No process listening on port ${SERVER_PORT}" "Server may not be running"
    fi
else
    print_result "WARN" "Cannot check port conflicts (netstat/ss not available)"
fi

# Summary
echo "========================================="
echo "Validation Summary"
echo "========================================="
echo ""

if [ "$all_passed" = true ]; then
    echo -e "${GREEN}✓ ALL CRITICAL TESTS PASSED${NC}"
    echo ""
    echo "Network configuration appears to be correct."
    echo "You should be able to connect to 1C:Enterprise server."
    echo ""
    echo "If you still experience issues:"
    echo "1. Run connection diagnostics:"
    echo "   ./scripts/diagnose-connection.sh ${SERVER_HOST} ${SERVER_PORT}"
    echo ""
    echo "2. Try retry connection:"
    echo "   ./scripts/retry-connection.sh ${SERVER_HOST} ${SERVER_PORT}"
    echo ""
    exit 0
else
    echo -e "${RED}✗ SOME TESTS FAILED${NC}"
    echo ""
    echo "Network validation found issues that need to be resolved."
    echo ""
    echo "Recommended actions:"
    echo "1. Review failed tests above"
    echo "2. Fix identified issues"
    echo "3. Re-run this validation script"
    echo "4. Check server logs for additional information"
    echo ""
    echo "For detailed diagnostics, run:"
    echo "  ./scripts/diagnose-connection.sh ${SERVER_HOST} ${SERVER_PORT}"
    echo ""
    exit 1
fi
