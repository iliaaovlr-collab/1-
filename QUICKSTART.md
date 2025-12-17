# Quick Start Guide - 1C:Enterprise Setup

This guide will help you get 1C:Enterprise up and running quickly.

## Prerequisites

Before starting, ensure you have:
- Ubuntu 24.04 LTS
- Sudo/root access
- Docker and Docker Compose installed (for Docker method)
- 1C:Enterprise distribution files (see where to get them below)

## Where to Get 1C:Enterprise

### Option 1: Official Website (Recommended)
1. Visit https://releases.1c.ru/
2. Register an account (free)
3. Download "1C:Предприятие 8.3" for Linux (DEB packages)
4. You'll need:
   - `1c-enterprise-server` - Server component
   - `1c-enterprise-client` - Thick client (optional)
   - `1c-enterprise-ws` - Web services (optional)

### Option 2: Trial Version
- 30-day free trial available at https://v8.1c.ru/
- Full functionality, no limitations during trial

### Option 3: Partner/Vendor
- Contact 1C partners in your region
- May include support packages

## Quick Start Options

### Option A: Docker Installation (Easiest)

1. **Get the packages:**
   ```bash
   # Place your downloaded .deb files in packages/ directory
   cp /path/to/downloads/*.deb packages/
   ```

2. **Edit the Dockerfile:**
   - Open `Dockerfile`
   - Uncomment lines 35-36 (COPY command)
   - Uncomment lines 39-41 (installation commands)
   - Update line 60 with correct 1C version path

3. **Build and start:**
   ```bash
   # Build the image
   docker build -t 1c-enterprise:latest .

   # Start services
   ./scripts/start.sh

   # Check status
   ./scripts/status.sh
   ```

4. **Access 1C:**
   - Server: `localhost:1540`
   - Web: `http://localhost`

### Option B: Native Installation

1. **Run the installation script:**
   ```bash
   sudo ./install_1c.sh
   ```

2. **Install the packages:**
   ```bash
   # Copy packages to installation directory
   sudo cp *.deb /opt/1c/downloads/

   # Install
   cd /opt/1c/downloads/
   sudo dpkg -i *.deb
   sudo apt-get install -f
   ```

3. **Start the service:**
   ```bash
   # Start 1C server
   sudo systemctl start srv1cv8-8.3@default
   sudo systemctl enable srv1cv8-8.3@default

   # Check status
   sudo systemctl status srv1cv8-8.3@default
   ```

## Creating Your First Database

### Using the script:
```bash
./scripts/create-infobase.sh mybase
```

### Manual creation:
```bash
# For Docker
docker exec -it 1c-enterprise-server \
  /opt/1cv8/x86_64/*/1cv8 CREATEINFOBASE File="/var/1cv8/mybase"

# For native installation
sudo /opt/1cv8/x86_64/*/1cv8 CREATEINFOBASE File="/var/1cv8/mybase"
```

## Connecting to Your Database

### Thick Client (Desktop)
1. Start 1C:Enterprise client
2. Add new infobase
3. Connection type: File or Client-Server
4. Path: `/var/1cv8/mybase` (file) or `localhost:1540/mybase` (server)

### Web Client
1. Open browser: `http://localhost/mybase`
2. Login with default credentials (if set)

### Configuration Mode
```bash
# Open configurator
/opt/1cv8/x86_64/*/1cv8 DESIGNER /F /var/1cv8/mybase
```

## Common Commands

### Docker
```bash
# Start services
./scripts/start.sh

# Stop services
./scripts/stop.sh

# Check status
./scripts/status.sh

# View logs
docker-compose logs -f

# Access container
docker exec -it 1c-enterprise-server bash
```

### Native Installation
```bash
# Service management
sudo systemctl start srv1cv8-8.3@default
sudo systemctl stop srv1cv8-8.3@default
sudo systemctl restart srv1cv8-8.3@default
sudo systemctl status srv1cv8-8.3@default

# View logs
sudo journalctl -u srv1cv8-8.3@default -f

# Check processes
ps aux | grep ragent
```

## Next Steps

1. **Configure PostgreSQL:**
   - Update passwords in `.env`
   - Create databases for infobases
   - Configure connection pooling

2. **Set up web access:**
   - Configure Apache virtual hosts
   - Set up SSL certificates
   - Configure authentication

3. **Create your application:**
   - Open configurator
   - Create database schema
   - Develop business logic
   - Deploy to users

## Troubleshooting

### Quick Diagnostic Tools

This setup includes powerful troubleshooting tools:

```bash
# Quick health check
./scripts/health-check.sh

# Network validation
./scripts/validate-network.sh localhost 1540

# Diagnose connection issues
./scripts/diagnose-connection.sh localhost 1540

# Retry connection with backoff
./scripts/retry-connection.sh localhost 1540 5
```

### Connection errors / Безуспешно

If you see "Попытка установить соединение была безуспешной":

```bash
# Run full diagnostics
./scripts/diagnose-connection.sh localhost 1540

# Check server status
./scripts/health-check.sh

# Start server if needed
./scripts/start.sh  # Docker
sudo systemctl start srv1cv8-8.3@default  # Native
```

### Service won't start
```bash
# Check logs
sudo journalctl -u srv1cv8-8.3@default -n 50

# Check ports
sudo netstat -tlnp | grep 1540

# Run health check
./scripts/health-check.sh
```

### Can't connect to database
```bash
# Test PostgreSQL
psql -h localhost -U postgres -l

# Validate network
./scripts/validate-network.sh

# Check firewall
sudo ufw status
sudo ufw allow 1540/tcp
```

### Docker container exits
```bash
# Check logs
docker logs 1c-enterprise-server

# Run health check
./scripts/health-check.sh

# Rebuild image
docker-compose down
docker build --no-cache -t 1c-enterprise:latest .
docker-compose up -d
```

## Getting Help

- **Full Documentation:** See [README.md](README.md)
- **1C Official Docs:** https://its.1c.ru/
- **Community Forum:** https://forum.infostart.ru/
- **This repo issues:** For setup-specific problems

## Important Notes

- **Licensing:** 1C:Enterprise requires a valid license for production use
- **Security:** Change all default passwords before production deployment
- **Backups:** Set up regular backups of your infobases
- **Updates:** Keep 1C:Enterprise and system packages updated

---

Happy developing with 1C:Enterprise! 🚀
