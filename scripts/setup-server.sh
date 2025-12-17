#!/bin/bash

# Script to set up 1C:Enterprise server for remote connections
# Скрипт для настройки сервера 1С для удалённых подключений

set -e

echo "=================================================="
echo "1C:Enterprise Server Setup Script"
echo "Скрипт настройки сервера 1С:Предприятие"
echo "=================================================="
echo ""

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to print colored messages
print_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if running as root
if [ "$EUID" -ne 0 ]; then
    print_error "Please run as root (use sudo)"
    exit 1
fi

# Get server IP
SERVER_IP=$(hostname -I | awk '{print $1}')
print_info "Server IP address: $SERVER_IP"

# Step 1: Check Docker installation
echo ""
echo "Step 1: Checking Docker installation..."
if command -v docker &> /dev/null; then
    print_info "Docker is installed: $(docker --version)"
else
    print_warning "Docker is not installed"
    read -p "Do you want to install Docker? (y/n) " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        print_info "Installing Docker..."
        curl -fsSL https://get.docker.com -o get-docker.sh
        sh get-docker.sh
        rm get-docker.sh
        print_info "Docker installed successfully"
    else
        print_error "Docker is required for this setup"
        exit 1
    fi
fi

# Check Docker Compose
if docker compose version &> /dev/null; then
    print_info "Docker Compose is installed"
else
    print_warning "Installing Docker Compose plugin..."
    apt-get update
    apt-get install -y docker-compose-plugin
fi

# Step 2: Check 1C packages
echo ""
echo "Step 2: Checking 1C:Enterprise packages..."
if [ -d "packages" ] && [ "$(ls -A packages/*.deb 2>/dev/null)" ]; then
    print_info "Found 1C packages in packages/ directory:"
    ls -lh packages/*.deb
else
    print_warning "No 1C:Enterprise packages found in packages/ directory"
    echo ""
    echo "Please download 1C:Enterprise packages from https://releases.1c.ru/"
    echo "You need:"
    echo "  - 1c-enterprise-server"
    echo "  - 1c-enterprise-common"
    echo "  - 1c-enterprise-ws (optional)"
    echo ""
    echo "After downloading, copy them to the packages/ directory:"
    echo "  mkdir -p packages"
    echo "  cp /path/to/*.deb packages/"
    echo ""
    exit 1
fi

# Step 3: Build Docker image
echo ""
echo "Step 3: Building 1C:Enterprise Docker image..."
print_info "This may take several minutes..."

if docker build -t 1c-enterprise:latest .; then
    print_info "Docker image built successfully"
else
    print_error "Failed to build Docker image"
    exit 1
fi

# Step 4: Start services
echo ""
echo "Step 4: Starting services..."
if docker compose up -d; then
    print_info "Services started successfully"
else
    print_error "Failed to start services"
    exit 1
fi

# Wait for services to start
print_info "Waiting for services to initialize..."
sleep 10

# Step 5: Check services status
echo ""
echo "Step 5: Checking services status..."
docker compose ps

# Step 6: Configure firewall
echo ""
echo "Step 6: Configuring firewall..."
if command -v ufw &> /dev/null; then
    print_info "Configuring UFW firewall..."
    ufw allow 1540/tcp comment "1C:Enterprise Server"
    ufw allow 1541/tcp comment "1C:Enterprise Agent"
    ufw allow 80/tcp comment "1C Web Client"
    ufw allow 443/tcp comment "1C Web Client HTTPS"
    ufw --force enable
    print_info "Firewall configured"
else
    print_warning "UFW not found, please configure firewall manually"
    echo "Required ports: 1540, 1541, 80, 443"
fi

# Step 7: Display connection information
echo ""
echo "=================================================="
echo "Setup Complete!"
echo "Установка завершена!"
echo "=================================================="
echo ""
echo "Server Information / Информация о сервере:"
echo "  IP Address: $SERVER_IP"
echo "  1C Server Port: 1540"
echo "  1C Agent Port: 1541"
echo "  Web Interface: http://$SERVER_IP"
echo ""
echo "Next Steps / Следующие шаги:"
echo "  1. Create an infobase / Создайте информационную базу:"
echo "     ./scripts/create-infobase.sh mybase"
echo ""
echo "  2. Connect from your computer / Подключитесь с вашего компьютера:"
echo "     Server: $SERVER_IP:1540"
echo "     Ref: mybase"
echo ""
echo "  3. Or use web client / Или используйте веб-клиент:"
echo "     http://$SERVER_IP/mybase"
echo ""
echo "Check services status / Проверить статус служб:"
echo "  docker compose ps"
echo "  docker compose logs -f"
echo ""
echo "See CONNECTION_GUIDE.md for detailed instructions"
echo "См. CONNECTION_GUIDE.md для подробных инструкций"
echo "=================================================="
