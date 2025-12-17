# 1C:Enterprise Troubleshooting Guide

This guide helps you diagnose and fix common connection and operational issues with 1C:Enterprise.

## Table of Contents

- [Quick Diagnostics](#quick-diagnostics)
- [Common Connection Errors](#common-connection-errors)
- [Network Issues](#network-issues)
- [Server Issues](#server-issues)
- [Database Issues](#database-issues)
- [Docker-Specific Issues](#docker-specific-issues)
- [Performance Issues](#performance-issues)
- [Diagnostic Tools](#diagnostic-tools)

---

## Quick Diagnostics

When experiencing connection issues, run these commands in order:

```bash
# 1. Validate network connectivity
./scripts/validate-network.sh [server_host] [server_port]

# 2. Diagnose connection issues
./scripts/diagnose-connection.sh [server_host] [server_port]

# 3. Retry connection with automatic backoff
./scripts/retry-connection.sh [server_host] [server_port] [max_retries]

# 4. Check server health
./scripts/health-check.sh
```

---

## Common Connection Errors

### Error: "Попытка установить соединение была безуспешной" (Connection attempt was unsuccessful)

**Full error message:**
```
Ошибка при выполнении операции с информационной базой
server_addr=tcp://[IP]:[PORT]
Попытка установить соединение была безуспешной, т.к. от другого компьютера
за требуемое время не получен нужный отклик, или было разорвано уже
установленное соединение из-за неверного отклика уже подключенного компьютера.
```

**Meaning:** The client cannot establish a connection to the 1C server, or an existing connection was dropped.

**Common Causes:**

1. **Server not running**
   ```bash
   # Check if server is running
   # Docker:
   docker ps | grep 1c-enterprise

   # Native:
   sudo systemctl status srv1cv8-8.3@default
   ```

2. **Incorrect server address or port**
   - Default port is 1540
   - Verify server IP/hostname
   ```bash
   ping [server_address]
   ```

3. **Firewall blocking connection**
   ```bash
   # Check firewall
   sudo ufw status

   # Allow 1C ports
   sudo ufw allow 1540/tcp
   sudo ufw allow 1541/tcp
   sudo ufw allow 1560:1591/tcp
   ```

4. **Network timeout**
   ```bash
   # Test port connectivity
   nc -zv [server_host] 1540
   ```

**Solutions:**

1. **Start the server:**
   ```bash
   # Docker
   ./scripts/start.sh

   # Native
   sudo systemctl start srv1cv8-8.3@default
   ```

2. **Verify server address:**
   - Check IP address: `ip addr show`
   - Update connection string with correct IP

3. **Configure firewall:**
   ```bash
   sudo ufw allow 1540/tcp
   sudo ufw allow 1541/tcp
   sudo ufw reload
   ```

4. **Use retry script:**
   ```bash
   ./scripts/retry-connection.sh [server_host] 1540 5
   ```

---

### Error: "Сервер не найден" (Server not found)

**Meaning:** The client cannot locate the server at the specified address.

**Solutions:**

1. **Verify DNS resolution:**
   ```bash
   nslookup [server_hostname]
   ```

2. **Use IP address instead of hostname:**
   - Replace hostname with IP in connection string

3. **Check network connectivity:**
   ```bash
   ping [server_address]
   traceroute [server_address]
   ```

---

### Error: "Отказано в доступе" (Access denied)

**Meaning:** Authentication failed or insufficient permissions.

**Solutions:**

1. **Verify credentials:**
   - Check username and password
   - Default admin credentials (if set)

2. **Check infobase permissions:**
   ```bash
   # For file-based infobase
   ls -la /var/1cv8/[infobase_name]

   # Fix permissions
   sudo chown -R usr1cv8:grp1cv8 /var/1cv8/[infobase_name]
   ```

3. **Reset administrator password:**
   ```bash
   /opt/1cv8/x86_64/*/1cv8 DESIGNER /F /var/1cv8/[infobase_name] /RestoreIBUserList
   ```

---

## Network Issues

### Cannot Connect to Remote Server

**Diagnostic steps:**

1. **Test basic connectivity:**
   ```bash
   ping [server_ip]
   ```

2. **Test port connectivity:**
   ```bash
   nc -zv [server_ip] 1540
   telnet [server_ip] 1540
   ```

3. **Check routing:**
   ```bash
   traceroute [server_ip]
   ip route show
   ```

4. **Check firewall on both client and server:**
   ```bash
   # On server
   sudo ufw status verbose
   sudo ufw allow from [client_ip] to any port 1540

   # On client
   sudo ufw status
   ```

### Port Already in Use

**Error:** Port 1540 is already bound

**Solutions:**

1. **Find process using the port:**
   ```bash
   sudo netstat -tlnp | grep 1540
   # or
   sudo ss -tlnp | grep 1540
   ```

2. **Kill the process:**
   ```bash
   sudo kill [PID]
   # or force kill
   sudo kill -9 [PID]
   ```

3. **Change 1C server port:**
   - Edit `.env` file
   - Update `SERVER_PORT` variable
   - Restart server

---

## Server Issues

### Server Won't Start

**Docker environment:**

```bash
# Check container status
docker ps -a | grep 1c-enterprise

# View logs
docker logs 1c-enterprise-server

# Restart container
docker-compose restart 1c-server

# Rebuild if needed
docker-compose down
docker-compose up -d --build
```

**Native installation:**

```bash
# Check service status
sudo systemctl status srv1cv8-8.3@default

# View logs
sudo journalctl -u srv1cv8-8.3@default -n 100 --no-pager

# Restart service
sudo systemctl restart srv1cv8-8.3@default

# Check for errors
sudo journalctl -u srv1cv8-8.3@default -p err
```

### Server Crashes or Exits Immediately

**Common causes:**

1. **Missing dependencies:**
   ```bash
   # Check for missing libraries
   ldd /opt/1cv8/x86_64/*/ragent

   # Install missing dependencies
   sudo apt-get install -f
   ```

2. **Configuration errors:**
   ```bash
   # Validate configuration
   cat /etc/1cv8/default/conf.cfg

   # Check for syntax errors in config
   ```

3. **Permission issues:**
   ```bash
   # Fix ownership
   sudo chown -R usr1cv8:grp1cv8 /opt/1cv8
   sudo chown -R usr1cv8:grp1cv8 /var/1cv8
   ```

---

## Database Issues

### Cannot Connect to PostgreSQL

**Diagnostic steps:**

1. **Check PostgreSQL status:**
   ```bash
   # Docker
   docker ps | grep postgres
   docker logs 1c-postgres

   # Native
   sudo systemctl status postgresql
   ```

2. **Test connection:**
   ```bash
   psql -h localhost -U postgres -l
   # or
   psql -h [postgres_host] -U postgres -d postgres
   ```

3. **Verify credentials:**
   - Check `.env` file
   - Verify POSTGRES_USER and POSTGRES_PASSWORD

4. **Check PostgreSQL configuration:**
   ```bash
   # Edit pg_hba.conf to allow connections
   sudo nano /etc/postgresql/*/main/pg_hba.conf

   # Add line:
   host    all    all    0.0.0.0/0    md5

   # Restart PostgreSQL
   sudo systemctl restart postgresql
   ```

### Infobase Not Found

**Solutions:**

1. **List existing infobases:**
   ```bash
   ls -la /var/1cv8/
   ```

2. **Create new infobase:**
   ```bash
   ./scripts/create-infobase.sh [infobase_name]
   ```

3. **Verify infobase path in connection string**

---

## Docker-Specific Issues

### Container Exits Immediately

**Diagnostic steps:**

1. **Check logs:**
   ```bash
   docker logs 1c-enterprise-server
   docker logs 1c-postgres
   ```

2. **Inspect container:**
   ```bash
   docker inspect 1c-enterprise-server
   ```

3. **Common fixes:**
   ```bash
   # Remove and rebuild
   docker-compose down -v
   docker-compose up -d --build

   # Check image exists
   docker images | grep 1c-enterprise
   ```

### Cannot Access Service from Host

**Solutions:**

1. **Verify port mapping:**
   ```bash
   docker ps
   # Look for PORT column: 0.0.0.0:1540->1540/tcp
   ```

2. **Check Docker network:**
   ```bash
   docker network ls
   docker network inspect 1c-network
   ```

3. **Test from inside container:**
   ```bash
   docker exec -it 1c-enterprise-server bash
   nc -zv localhost 1540
   ```

### Volume Permission Issues

**Solutions:**

```bash
# Fix permissions on host
sudo chown -R 1000:1000 ./bases
sudo chown -R 1000:1000 ./config

# Or run container as root (not recommended for production)
# Edit docker-compose.yml and add:
user: "0:0"
```

---

## Performance Issues

### Slow Connections

**Diagnostic steps:**

1. **Test network latency:**
   ```bash
   ping -c 10 [server_address]
   ```

2. **Check server load:**
   ```bash
   # Docker
   docker stats 1c-enterprise-server

   # Native
   top
   htop
   ```

3. **Monitor 1C processes:**
   ```bash
   ps aux | grep rphost
   ps aux | grep ragent
   ```

**Optimization:**

1. **Increase worker processes** (in 1C cluster console)
2. **Add more memory** to Docker container
3. **Use SSD** for infobase storage
4. **Optimize database** queries

### High Memory Usage

**Solutions:**

1. **Increase Docker memory limit:**
   ```yaml
   # In docker-compose.yml
   services:
     1c-server:
       deploy:
         resources:
           limits:
             memory: 4G
   ```

2. **Adjust 1C server settings:**
   - Reduce number of worker processes
   - Adjust memory limits in cluster console

3. **Monitor and analyze:**
   ```bash
   docker stats --no-stream
   free -h
   ```

---

## Diagnostic Tools

### Built-in Scripts

1. **validate-network.sh** - Comprehensive network validation
   ```bash
   ./scripts/validate-network.sh [server_host] [server_port]
   ```

2. **diagnose-connection.sh** - Connection diagnostics
   ```bash
   ./scripts/diagnose-connection.sh [server_host] [server_port]
   ```

3. **retry-connection.sh** - Connection retry with backoff
   ```bash
   ./scripts/retry-connection.sh [server_host] [server_port] [max_retries]
   ```

4. **health-check.sh** - Server health monitoring
   ```bash
   ./scripts/health-check.sh
   ```

### System Tools

```bash
# Network diagnostics
ping [host]                    # Test connectivity
traceroute [host]             # Trace network path
nc -zv [host] [port]          # Test port connectivity
nmap [host]                   # Scan ports
netstat -tuln                 # Show listening ports
ss -tuln                      # Alternative to netstat

# Process monitoring
ps aux | grep 1c              # Show 1C processes
top                           # Monitor system resources
htop                          # Interactive process viewer
lsof -i :[port]              # Show processes using port

# Log viewing
tail -f [logfile]             # Follow log in real-time
journalctl -u [service] -f    # Follow systemd service logs
docker logs -f [container]    # Follow Docker logs

# Network traffic
tcpdump -i any port 1540      # Capture 1C traffic
wireshark                     # GUI packet analyzer
```

---

## Getting Additional Help

If you still experience issues after trying these solutions:

1. **Check logs thoroughly:**
   ```bash
   # System logs
   sudo journalctl -xe

   # 1C logs (if available)
   ls -la /var/log/1cv8/

   # Docker logs
   docker-compose logs --tail=100
   ```

2. **Gather diagnostic information:**
   ```bash
   # System info
   uname -a
   cat /etc/os-release

   # 1C version
   /opt/1cv8/x86_64/*/1cv8 --version

   # Network config
   ip addr show
   ip route show
   ```

3. **Community resources:**
   - Official 1C documentation: https://its.1c.ru/
   - 1C InfoStart forum: https://forum.infostart.ru/
   - This repository issues: For setup-specific problems

4. **Create support ticket with:**
   - Exact error message (in Russian and English if possible)
   - Output from diagnostic scripts
   - System information (OS, version, etc.)
   - Steps to reproduce the issue
   - What you've already tried

---

## Prevention and Best Practices

### Regular Maintenance

```bash
# Update system packages
sudo apt-get update && sudo apt-get upgrade

# Check disk space
df -h

# Monitor logs
sudo journalctl --disk-usage

# Backup infobases
tar -czf backup-$(date +%Y%m%d).tar.gz /var/1cv8/
```

### Security

```bash
# Keep firewall enabled
sudo ufw enable
sudo ufw allow 1540/tcp

# Change default passwords
# Update .env file

# Use SSL/TLS for production
# Configure Apache with certificates

# Regular updates
sudo apt-get update
docker pull 1c-enterprise:latest
```

### Monitoring

Set up monitoring for:
- Server uptime
- Port availability
- Disk space
- Memory usage
- Connection count
- Error rates in logs

---

## Quick Reference

### Common Ports

| Service | Port | Protocol |
|---------|------|----------|
| 1C Server | 1540 | TCP |
| 1C Agent | 1541 | TCP |
| Working Processes | 1560-1591 | TCP |
| PostgreSQL | 5432 | TCP |
| HTTP | 80 | TCP |
| HTTPS | 443 | TCP |

### Common Paths

| Description | Path |
|-------------|------|
| 1C Installation | /opt/1cv8/ |
| Infobases | /var/1cv8/ |
| Config Files | /etc/1cv8/ |
| Logs | /var/log/1cv8/ |
| Scripts | ./scripts/ |

### Quick Commands Reference

```bash
# Start services
./scripts/start.sh                              # Docker
sudo systemctl start srv1cv8-8.3@default        # Native

# Stop services
./scripts/stop.sh                               # Docker
sudo systemctl stop srv1cv8-8.3@default         # Native

# Check status
./scripts/status.sh                             # Docker
sudo systemctl status srv1cv8-8.3@default       # Native

# View logs
docker-compose logs -f                          # Docker
sudo journalctl -u srv1cv8-8.3@default -f       # Native

# Test connection
./scripts/retry-connection.sh localhost 1540 5

# Diagnose issues
./scripts/diagnose-connection.sh localhost 1540
```

---

**Last Updated:** 2024-12-17
