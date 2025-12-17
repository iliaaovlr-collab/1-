#!/bin/bash

# 1C:Enterprise Health Check Script
# Monitors server health, resource usage, and connectivity

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
SERVER_PORT="${SERVER_PORT:-1540}"
AGENT_PORT="${AGENT_PORT:-1541}"
POSTGRES_PORT="${POSTGRES_PORT:-5432}"

# Thresholds
CPU_THRESHOLD=80
MEM_THRESHOLD=85
DISK_THRESHOLD=90

echo "========================================="
echo "1C:Enterprise Server Health Check"
echo "========================================="
echo ""
echo "Time: $(date)"
echo ""

# Track overall health
all_healthy=true
warnings=0
critical=0

# Function to print health status
print_health() {
    local status=$1
    local component=$2
    local message=$3
    local details=$4

    if [ "$status" == "HEALTHY" ]; then
        echo -e "${GREEN}✓ HEALTHY${NC} - ${component}"
    elif [ "$status" == "WARNING" ]; then
        echo -e "${YELLOW}⚠ WARNING${NC} - ${component}"
        warnings=$((warnings + 1))
    else
        echo -e "${RED}✗ CRITICAL${NC} - ${component}"
        critical=$((critical + 1))
        all_healthy=false
    fi

    if [ ! -z "$message" ]; then
        echo "            ${message}"
    fi
    if [ ! -z "$details" ]; then
        echo "            ${details}"
    fi
    echo ""
}

# Check 1: Docker container health (if using Docker)
echo "=== Docker Services ==="
echo ""

if command -v docker > /dev/null 2>&1; then
    # Check 1C server container
    if docker ps --format '{{.Names}}' | grep -q "1c-enterprise-server"; then
        CONTAINER_STATUS=$(docker inspect --format='{{.State.Status}}' 1c-enterprise-server)
        if [ "$CONTAINER_STATUS" == "running" ]; then
            UPTIME=$(docker inspect --format='{{.State.StartedAt}}' 1c-enterprise-server)
            print_health "HEALTHY" "1C Server Container" "Status: Running" "Started: $UPTIME"
        else
            print_health "CRITICAL" "1C Server Container" "Status: $CONTAINER_STATUS" "Container is not running"
        fi
    else
        if docker ps -a --format '{{.Names}}' | grep -q "1c-enterprise-server"; then
            print_health "CRITICAL" "1C Server Container" "Container exists but not running" "Start with: docker-compose up -d"
        else
            print_health "WARNING" "1C Server Container" "Container not found" "Possibly native installation"
        fi
    fi

    # Check PostgreSQL container
    if docker ps --format '{{.Names}}' | grep -q "1c-postgres"; then
        CONTAINER_STATUS=$(docker inspect --format='{{.State.Status}}' 1c-postgres)
        if [ "$CONTAINER_STATUS" == "running" ]; then
            print_health "HEALTHY" "PostgreSQL Container" "Status: Running"
        else
            print_health "CRITICAL" "PostgreSQL Container" "Status: $CONTAINER_STATUS"
        fi
    else
        print_health "WARNING" "PostgreSQL Container" "Container not found" "May be external database"
    fi
else
    print_health "WARNING" "Docker" "Docker not available" "Checking native installation..."
fi

# Check 2: System services (native installation)
echo "=== System Services ==="
echo ""

if systemctl list-units --all 2>/dev/null | grep -q "srv1cv8"; then
    SERVICE_NAME=$(systemctl list-units --all | grep "srv1cv8" | awk '{print $1}' | head -1)
    if systemctl is-active "${SERVICE_NAME}" > /dev/null 2>&1; then
        print_health "HEALTHY" "1C System Service" "Service: ${SERVICE_NAME}" "Status: Active"
    else
        print_health "CRITICAL" "1C System Service" "Service: ${SERVICE_NAME}" "Status: Inactive"
    fi
else
    print_health "WARNING" "1C System Service" "No systemd service found" "May be Docker installation"
fi

# Check 3: Port availability
echo "=== Network Services ==="
echo ""

# Check 1C server port
if command -v nc > /dev/null 2>&1; then
    if nc -zv -w 3 localhost "${SERVER_PORT}" 2>&1 | grep -q "succeeded"; then
        print_health "HEALTHY" "1C Server Port" "Port ${SERVER_PORT} is accessible"
    else
        print_health "CRITICAL" "1C Server Port" "Port ${SERVER_PORT} is not accessible" "Server may be down"
    fi
else
    if timeout 3 bash -c "cat < /dev/null > /dev/tcp/localhost/${SERVER_PORT}" 2>/dev/null; then
        print_health "HEALTHY" "1C Server Port" "Port ${SERVER_PORT} is accessible"
    else
        print_health "CRITICAL" "1C Server Port" "Port ${SERVER_PORT} is not accessible"
    fi
fi

# Check 1C agent port
if command -v nc > /dev/null 2>&1; then
    if nc -zv -w 3 localhost "${AGENT_PORT}" 2>&1 | grep -q "succeeded"; then
        print_health "HEALTHY" "1C Agent Port" "Port ${AGENT_PORT} is accessible"
    else
        print_health "WARNING" "1C Agent Port" "Port ${AGENT_PORT} is not accessible"
    fi
fi

# Check PostgreSQL port
if command -v nc > /dev/null 2>&1; then
    if nc -zv -w 3 localhost "${POSTGRES_PORT}" 2>&1 | grep -q "succeeded"; then
        print_health "HEALTHY" "PostgreSQL Port" "Port ${POSTGRES_PORT} is accessible"
    else
        print_health "WARNING" "PostgreSQL Port" "Port ${POSTGRES_PORT} is not accessible" "Database may be external"
    fi
fi

# Check 4: System resources
echo "=== System Resources ==="
echo ""

# CPU usage
if command -v top > /dev/null 2>&1; then
    CPU_IDLE=$(top -bn1 | grep "Cpu(s)" | sed "s/.*, *\([0-9.]*\)%* id.*/\1/" | cut -d. -f1)
    CPU_USAGE=$((100 - CPU_IDLE))

    if [ $CPU_USAGE -lt $CPU_THRESHOLD ]; then
        print_health "HEALTHY" "CPU Usage" "${CPU_USAGE}% utilized"
    elif [ $CPU_USAGE -lt 95 ]; then
        print_health "WARNING" "CPU Usage" "${CPU_USAGE}% utilized" "High CPU usage detected"
    else
        print_health "CRITICAL" "CPU Usage" "${CPU_USAGE}% utilized" "Critical CPU usage"
    fi
else
    print_health "WARNING" "CPU Usage" "Cannot determine CPU usage" "top command not available"
fi

# Memory usage
if command -v free > /dev/null 2>&1; then
    MEM_INFO=$(free | grep Mem)
    TOTAL_MEM=$(echo $MEM_INFO | awk '{print $2}')
    USED_MEM=$(echo $MEM_INFO | awk '{print $3}')
    MEM_PERCENT=$((USED_MEM * 100 / TOTAL_MEM))

    if [ $MEM_PERCENT -lt $MEM_THRESHOLD ]; then
        print_health "HEALTHY" "Memory Usage" "${MEM_PERCENT}% utilized ($(($USED_MEM / 1024))MB / $(($TOTAL_MEM / 1024))MB)"
    elif [ $MEM_PERCENT -lt 95 ]; then
        print_health "WARNING" "Memory Usage" "${MEM_PERCENT}% utilized" "High memory usage detected"
    else
        print_health "CRITICAL" "Memory Usage" "${MEM_PERCENT}% utilized" "Critical memory usage"
    fi
else
    print_health "WARNING" "Memory Usage" "Cannot determine memory usage"
fi

# Disk usage
if command -v df > /dev/null 2>&1; then
    DISK_USAGE=$(df -h / | tail -1 | awk '{print $5}' | sed 's/%//')

    if [ $DISK_USAGE -lt $DISK_THRESHOLD ]; then
        print_health "HEALTHY" "Disk Space" "${DISK_USAGE}% utilized"
    elif [ $DISK_USAGE -lt 97 ]; then
        print_health "WARNING" "Disk Space" "${DISK_USAGE}% utilized" "Low disk space"
    else
        print_health "CRITICAL" "Disk Space" "${DISK_USAGE}% utilized" "Critical disk space"
    fi

    # Check 1C data directory specifically
    if [ -d "/var/1cv8" ]; then
        DATA_DISK_USAGE=$(df -h /var/1cv8 | tail -1 | awk '{print $5}' | sed 's/%//')
        DATA_DISK_AVAIL=$(df -h /var/1cv8 | tail -1 | awk '{print $4}')

        if [ $DATA_DISK_USAGE -lt $DISK_THRESHOLD ]; then
            print_health "HEALTHY" "1C Data Disk" "${DATA_DISK_USAGE}% utilized (${DATA_DISK_AVAIL} available)"
        else
            print_health "WARNING" "1C Data Disk" "${DATA_DISK_USAGE}% utilized" "Low disk space for infobases"
        fi
    fi
else
    print_health "WARNING" "Disk Space" "Cannot determine disk usage"
fi

# Check 5: Process status
echo "=== Process Status ==="
echo ""

# Count 1C processes
if command -v pgrep > /dev/null 2>&1; then
    RAGENT_COUNT=$(pgrep -c ragent 2>/dev/null || echo 0)
    RPHOST_COUNT=$(pgrep -c rphost 2>/dev/null || echo 0)
    RMNGR_COUNT=$(pgrep -c rmngr 2>/dev/null || echo 0)

    if [ $RAGENT_COUNT -gt 0 ]; then
        print_health "HEALTHY" "Cluster Agent" "${RAGENT_COUNT} process(es) running"
    else
        if docker ps | grep -q "1c-enterprise-server"; then
            print_health "WARNING" "Cluster Agent" "No ragent process found on host" "Running in Docker container"
        else
            print_health "CRITICAL" "Cluster Agent" "No ragent process running" "Server may be down"
        fi
    fi

    if [ $RPHOST_COUNT -gt 0 ]; then
        print_health "HEALTHY" "Working Processes" "${RPHOST_COUNT} worker process(es) running"
    else
        print_health "WARNING" "Working Processes" "No rphost processes found" "May be normal if no active connections"
    fi

    if [ $RMNGR_COUNT -gt 0 ]; then
        print_health "HEALTHY" "Cluster Manager" "${RMNGR_COUNT} process(es) running"
    fi
else
    print_health "WARNING" "Process Status" "Cannot check processes" "pgrep not available"
fi

# Check 6: Log files
echo "=== Log Files ==="
echo ""

# Check for recent errors in logs
if [ -d "/var/log/1cv8" ]; then
    LOG_SIZE=$(du -sh /var/log/1cv8 2>/dev/null | cut -f1)
    print_health "HEALTHY" "1C Logs Directory" "Size: ${LOG_SIZE}" "Location: /var/log/1cv8"
elif systemctl list-units --all 2>/dev/null | grep -q "srv1cv8"; then
    SERVICE_NAME=$(systemctl list-units --all | grep "srv1cv8" | awk '{print $1}' | head -1)
    ERROR_COUNT=$(sudo journalctl -u "${SERVICE_NAME}" -p err --since "1 hour ago" 2>/dev/null | grep -c "^--" || echo 0)

    if [ $ERROR_COUNT -eq 0 ]; then
        print_health "HEALTHY" "System Logs" "No errors in last hour"
    elif [ $ERROR_COUNT -lt 10 ]; then
        print_health "WARNING" "System Logs" "${ERROR_COUNT} errors in last hour"
    else
        print_health "CRITICAL" "System Logs" "${ERROR_COUNT} errors in last hour" "Check logs: sudo journalctl -u ${SERVICE_NAME} -p err"
    fi
else
    print_health "WARNING" "Logs" "Cannot check logs" "Log location unknown"
fi

# Check 7: Database connectivity
echo "=== Database Connectivity ==="
echo ""

if command -v psql > /dev/null 2>&1; then
    if psql -h localhost -U postgres -l > /dev/null 2>&1; then
        print_health "HEALTHY" "PostgreSQL Connection" "Database is accessible"
    else
        print_health "WARNING" "PostgreSQL Connection" "Cannot connect to database" "May require authentication"
    fi
else
    print_health "WARNING" "PostgreSQL Connection" "psql not available" "Cannot test database connection"
fi

# Summary
echo "========================================="
echo "Health Check Summary"
echo "========================================="
echo ""

echo "Warnings: ${warnings}"
echo "Critical Issues: ${critical}"
echo ""

if [ "$all_healthy" = true ] && [ $warnings -eq 0 ]; then
    echo -e "${GREEN}✓ ALL SYSTEMS HEALTHY${NC}"
    echo ""
    echo "Your 1C:Enterprise server is operating normally."
    exit 0
elif [ "$all_healthy" = true ]; then
    echo -e "${YELLOW}⚠ HEALTHY WITH WARNINGS${NC}"
    echo ""
    echo "Server is operational but has some warnings."
    echo "Review warnings above and take appropriate action."
    exit 0
else
    echo -e "${RED}✗ CRITICAL ISSUES DETECTED${NC}"
    echo ""
    echo "Your 1C:Enterprise server has critical issues that need immediate attention."
    echo ""
    echo "Recommended actions:"
    echo "1. Review critical issues above"
    echo "2. Check detailed diagnostics:"
    echo "   ./scripts/diagnose-connection.sh localhost ${SERVER_PORT}"
    echo "3. View server logs:"
    echo "   docker-compose logs -f (Docker)"
    echo "   sudo journalctl -u srv1cv8-8.3@default -f (Native)"
    echo "4. Consult TROUBLESHOOTING.md for solutions"
    echo ""
    exit 1
fi
