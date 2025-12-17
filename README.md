# 1C:Enterprise Installation Guide

This repository contains scripts and configurations for installing and running 1C:Enterprise on Ubuntu 24.04 LTS.

## 🚀 Quick Links

- **[CONNECTION_GUIDE.md](CONNECTION_GUIDE.md)** - Как подключиться к базе 1С с вашего компьютера / How to connect to 1C database from your computer
- **[QUICKSTART.md](QUICKSTART.md)** - Быстрый старт / Quick start guide

## Overview

1C:Enterprise is a platform for business applications development. This setup includes:
- Installation scripts for native Linux installation
- Docker-based deployment option
- PostgreSQL database configuration
- Web server setup for 1C web client

## Prerequisites

### For Native Installation
- Ubuntu 24.04 LTS (amd64)
- Root or sudo access
- Internet connection
- 1C:Enterprise distribution files (.deb packages)

### For Docker Installation
- Docker Engine 20.10+
- Docker Compose 2.0+
- At least 4GB RAM
- 20GB free disk space

## Installation Methods

### Method 1: Native Installation

1. **Prepare the system:**
   ```bash
   sudo bash install_1c.sh
   ```

2. **Download 1C:Enterprise packages:**
   - Visit https://releases.1c.ru/ (requires account)
   - Download the following packages for Ubuntu:
     - 1c-enterprise-server
     - 1c-enterprise-client (optional)
     - 1c-enterprise-ws (web services, optional)

3. **Place packages in the download directory:**
   ```bash
   sudo cp *.deb /opt/1c/downloads/
   ```

4. **Install packages:**
   ```bash
   cd /opt/1c/downloads/
   sudo dpkg -i *.deb
   sudo apt-get install -f
   ```

5. **Start the server:**
   ```bash
   sudo systemctl start srv1cv8-8.3@default
   sudo systemctl enable srv1cv8-8.3@default
   ```

### Method 2: Docker Installation

1. **Prepare the Docker image:**
   - Download 1C:Enterprise .deb packages
   - Create a `packages` directory:
     ```bash
     mkdir -p packages
     cp /path/to/1c/*.deb packages/
     ```

2. **Edit Dockerfile:**
   - Uncomment the COPY and installation commands
   - Update version numbers if needed

3. **Build the image:**
   ```bash
   docker build -t 1c-enterprise:latest .
   ```

4. **Start the services:**
   ```bash
   docker-compose up -d
   ```

5. **Check the status:**
   ```bash
   docker-compose ps
   docker-compose logs -f 1c-server
   ```

## Configuration

### Database Setup

The default configuration uses PostgreSQL. Connection settings:
- Host: localhost (or postgres in Docker)
- Port: 5432
- User: postgres
- Password: postgres (change in production!)

### Server Ports

- 1540: 1C:Enterprise server
- 1541: 1C:Enterprise cluster agent
- 1560-1591: Working process connections
- 5432: PostgreSQL
- 80/443: Web server

### Creating Your First Infobase

#### Using 1C:Enterprise client:
```bash
# Start the configurator
/opt/1cv8/x86_64/8.3.*/1cv8 CREATEINFOBASE

# Or via command line
/opt/1cv8/x86_64/8.3.*/1cv8 CREATEINFOBASE File="/var/1cv8/mybase"
```

#### Using web interface:
```
http://localhost/mybase
```

## Directory Structure

```
.
├── README.md                   # This file
├── install_1c.sh              # Native installation script
├── Dockerfile                 # Docker image definition
├── docker-compose.yml         # Docker services configuration
├── config/                    # Configuration files
│   └── apache/               # Apache web server config
├── bases/                     # 1C infobases storage
├── packages/                  # Place .deb files here
└── web/                       # Web client files
```

## Troubleshooting

### Issue: Server won't start
```bash
# Check logs
sudo journalctl -u srv1cv8-8.3@default -n 50

# Check if ports are available
sudo netstat -tlnp | grep 1540
```

### Issue: Database connection failed
```bash
# Verify PostgreSQL is running
sudo systemctl status postgresql

# Test connection
psql -h localhost -U postgres -l
```

### Issue: Docker container exits immediately
```bash
# Check logs
docker logs 1c-enterprise-server

# Verify image built correctly
docker images | grep 1c-enterprise
```

## Getting 1C:Enterprise Distribution

### Official Sources
1. **1C Portal** - https://releases.1c.ru/
   - Requires registration
   - Free demo versions available
   - Full licenses require purchase

2. **Partner Channels**
   - Contact 1C partners in your region
   - May include support and training

3. **Trial Version**
   - 30-day trial available on official website
   - Full functionality

## Security Considerations

1. **Change default passwords:**
   - PostgreSQL password
   - 1C administrator password

2. **Configure firewall:**
   ```bash
   sudo ufw allow 1540/tcp
   sudo ufw allow 80/tcp
   sudo ufw enable
   ```

3. **Use SSL/TLS:**
   - Configure Apache with SSL certificates
   - Use encrypted database connections

4. **Regular updates:**
   - Keep 1C:Enterprise updated
   - Update system packages regularly

## Remote Connection / Удалённое подключение

### Quick Setup / Быстрая настройка

For detailed instructions on connecting to your 1C database from a remote computer, see **[CONNECTION_GUIDE.md](CONNECTION_GUIDE.md)**.

Для подробных инструкций по подключению к базе 1С с удалённого компьютера см. **[CONNECTION_GUIDE.md](CONNECTION_GUIDE.md)**.

### Automated Setup Script / Автоматическая настройка

Use the automated setup script to quickly configure the server:

```bash
sudo ./scripts/setup-server.sh
```

This script will:
- Install Docker if needed
- Build 1C:Enterprise image
- Start all services
- Configure firewall
- Display connection information

### Check Connection / Проверка подключения

To verify that your server is ready for remote connections:

```bash
./scripts/check-connection.sh
```

### Connection Methods / Способы подключения

1. **Thick Client (Толстый клиент)**
   - Server: `YOUR_SERVER_IP:1540`
   - Ref: `your_infobase_name`

2. **Web Client (Веб-клиент)**
   - URL: `http://YOUR_SERVER_IP/your_infobase_name`

3. **Connection String (Строка подключения)**
   ```
   Srvr="YOUR_SERVER_IP:1540";Ref="your_infobase_name"
   ```

## Additional Resources

- Official Documentation: https://its.1c.ru/
- Community Forum: https://forum.infostart.ru/
- Knowledge Base: https://kb.1c-bitrix.ru/

## License

This installation setup is provided as-is. 1C:Enterprise itself requires a valid license from 1C Company.

## Support

For issues related to:
- This installation setup: Open an issue in this repository
- 1C:Enterprise software: Contact 1C support or partners
