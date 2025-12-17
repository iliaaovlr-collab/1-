#!/bin/bash

# 1C:Enterprise Connection Retry Script
# Attempts to connect to 1C server with exponential backoff retry logic

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
SERVER_HOST="${1:-localhost}"
SERVER_PORT="${2:-1540}"
MAX_RETRIES="${3:-5}"
INITIAL_BACKOFF=2

# Usage
if [ "$1" == "-h" ] || [ "$1" == "--help" ]; then
    echo "Usage: $0 [server_host] [server_port] [max_retries]"
    echo ""
    echo "Arguments:"
    echo "  server_host   - Server hostname or IP (default: localhost)"
    echo "  server_port   - Server port (default: 1540)"
    echo "  max_retries   - Maximum retry attempts (default: 5)"
    echo ""
    echo "Examples:"
    echo "  $0                           # Connect to localhost:1540, 5 retries"
    echo "  $0 192.168.1.100             # Connect to 192.168.1.100:1540"
    echo "  $0 server.local 1540 10      # Custom host, port, and retries"
    echo ""
    exit 0
fi

echo "======================================"
echo "1C:Enterprise Connection Retry"
echo "======================================"
echo ""
echo "Target: ${SERVER_HOST}:${SERVER_PORT}"
echo "Max retries: ${MAX_RETRIES}"
echo "Time: $(date)"
echo ""

# Function to check connection
check_connection() {
    local host=$1
    local port=$2

    if command -v nc > /dev/null 2>&1; then
        nc -zv -w 5 "${host}" "${port}" > /dev/null 2>&1
        return $?
    else
        # Fallback to timeout and /dev/tcp
        timeout 5 bash -c "cat < /dev/null > /dev/tcp/${host}/${port}" > /dev/null 2>&1
        return $?
    fi
}

# Function to calculate backoff time
calculate_backoff() {
    local attempt=$1
    local backoff=$((INITIAL_BACKOFF ** attempt))

    # Cap at 60 seconds
    if [ $backoff -gt 60 ]; then
        backoff=60
    fi

    echo $backoff
}

# Main retry logic
attempt=0
connected=false

while [ $attempt -lt $MAX_RETRIES ]; do
    attempt=$((attempt + 1))

    echo -e "${BLUE}[Attempt $attempt/$MAX_RETRIES]${NC} Trying to connect to ${SERVER_HOST}:${SERVER_PORT}..."

    if check_connection "${SERVER_HOST}" "${SERVER_PORT}"; then
        echo -e "${GREEN}✓ SUCCESS${NC} - Connected to ${SERVER_HOST}:${SERVER_PORT}"
        echo ""
        echo "Connection established successfully!"
        echo "You can now use the 1C:Enterprise client to connect."
        connected=true
        break
    else
        if [ $attempt -lt $MAX_RETRIES ]; then
            backoff=$(calculate_backoff $attempt)
            echo -e "${YELLOW}✗ FAILED${NC} - Connection unsuccessful"
            echo -e "${YELLOW}⏱  Waiting ${backoff} seconds before retry...${NC}"
            echo ""

            sleep $backoff
        else
            echo -e "${RED}✗ FAILED${NC} - Connection unsuccessful"
        fi
    fi
done

echo ""
echo "======================================"

if [ "$connected" = true ]; then
    echo "Result: Connection Successful"
    echo "======================================"
    echo ""
    exit 0
else
    echo "Result: Connection Failed"
    echo "======================================"
    echo ""
    echo "After ${MAX_RETRIES} attempts, could not connect to ${SERVER_HOST}:${SERVER_PORT}"
    echo ""
    echo "Possible causes:"
    echo "1. Server is not running or not accessible"
    echo "2. Incorrect server address or port"
    echo "3. Firewall blocking connections"
    echo "4. Network connectivity issues"
    echo ""
    echo "Next steps:"
    echo "1. Run diagnostics:"
    echo "   ./scripts/diagnose-connection.sh ${SERVER_HOST} ${SERVER_PORT}"
    echo ""
    echo "2. Check if server is running:"
    echo "   Docker: docker ps | grep 1c-enterprise"
    echo "   Native: sudo systemctl status srv1cv8-8.3@default"
    echo ""
    echo "3. Start the server:"
    echo "   Docker: ./scripts/start.sh"
    echo "   Native: sudo systemctl start srv1cv8-8.3@default"
    echo ""
    echo "4. Check firewall:"
    echo "   sudo ufw status"
    echo "   sudo ufw allow ${SERVER_PORT}/tcp"
    echo ""
    exit 1
fi
