# Server Setup Guide

This guide explains how to deploy the API Caller Project using either Nginx or Apache as a reverse proxy.

## Prerequisites

- Ubuntu/Debian Linux server (or similar)
- Node.js installed (v14 or higher)
- Redis server installed and running
- Root or sudo access

## Table of Contents

1. [Application Setup](#application-setup)
2. [PM2 Process Manager](#pm2-process-manager)
3. [Nginx Setup](#nginx-setup)
4. [Apache Setup](#apache-setup)
5. [SSL/HTTPS Configuration](#ssl-https-configuration)
6. [Firewall Configuration](#firewall-configuration)
7. [Troubleshooting](#troubleshooting)

---

## Application Setup

### 1. Clone and Install

```bash
# Navigate to your application directory
cd /var/www/api-caller-project

# Install dependencies
npm install

# Copy and configure environment variables
cp .env.example .env
nano .env  # Edit with your credentials
```

### 2. Install Redis

```bash
# Ubuntu/Debian
sudo apt update
sudo apt install redis-server

# Start Redis
sudo systemctl start redis-server
sudo systemctl enable redis-server

# Verify Redis is running
redis-cli ping  # Should return: PONG
```

### 3. Test the Application

```bash
# Test run
npm start

# Test endpoints
curl http://localhost:3000/exams
```

---

## PM2 Process Manager

PM2 keeps your Node.js application running in the background and restarts it automatically if it crashes.

### Install PM2

```bash
sudo npm install -g pm2
```

### Start Application with PM2

```bash
# Start the application
pm2 start index.js --name "api-caller"

# Save PM2 configuration
pm2 save

# Enable PM2 to start on system boot
pm2 startup
# Follow the command it outputs
```

### PM2 Useful Commands

```bash
# View running processes
pm2 list

# View logs
pm2 logs api-caller

# Restart application
pm2 restart api-caller

# Stop application
pm2 stop api-caller

# Monitor
pm2 monit
```

---

## Nginx Setup

### 1. Install Nginx

```bash
sudo apt update
sudo apt install nginx
```

### 2. Configure Nginx

```bash
# Copy the configuration file
sudo cp server-scripts/nginx.conf /etc/nginx/sites-available/api-caller

# Edit the configuration
sudo nano /etc/nginx/sites-available/api-caller
# Replace 'your-domain.com' with your actual domain

# Create symbolic link to enable the site
sudo ln -s /etc/nginx/sites-available/api-caller /etc/nginx/sites-enabled/

# Remove default site (optional)
sudo rm /etc/nginx/sites-enabled/default

# Test Nginx configuration
sudo nginx -t

# Restart Nginx
sudo systemctl restart nginx
sudo systemctl enable nginx
```

### 3. Verify Nginx Setup

```bash
# Check Nginx status
sudo systemctl status nginx

# Test the API through Nginx
curl http://your-domain.com/exams
```

---

## Apache Setup

### 1. Install Apache

```bash
sudo apt update
sudo apt install apache2
```

### 2. Enable Required Modules

```bash
sudo a2enmod proxy
sudo a2enmod proxy_http
sudo a2enmod headers
sudo a2enmod rewrite
sudo a2enmod ssl  # If using HTTPS
```

### 3. Configure Apache

```bash
# Copy the configuration file
sudo cp server-scripts/apache.conf /etc/apache2/sites-available/api-caller.conf

# Edit the configuration
sudo nano /etc/apache2/sites-available/api-caller.conf
# Replace 'your-domain.com' with your actual domain

# Enable the site
sudo a2ensite api-caller.conf

# Disable default site (optional)
sudo a2dissite 000-default.conf

# Test Apache configuration
sudo apache2ctl configtest

# Restart Apache
sudo systemctl restart apache2
sudo systemctl enable apache2
```

### 4. Verify Apache Setup

```bash
# Check Apache status
sudo systemctl status apache2

# Test the API through Apache
curl http://your-domain.com/exams
```

---

## SSL/HTTPS Configuration

### Using Let's Encrypt (Free SSL Certificate)

#### For Nginx:

```bash
# Install Certbot
sudo apt install certbot python3-certbot-nginx

# Obtain and install certificate
sudo certbot --nginx -d your-domain.com -d www.your-domain.com

# Certbot will automatically configure SSL in Nginx
```

#### For Apache:

```bash
# Install Certbot
sudo apt install certbot python3-certbot-apache

# Obtain and install certificate
sudo certbot --apache -d your-domain.com -d www.your-domain.com

# Certbot will automatically configure SSL in Apache
```

### Auto-renewal

```bash
# Test renewal
sudo certbot renew --dry-run

# Certificates will auto-renew via systemd timer
sudo systemctl status certbot.timer
```

### Manual SSL Configuration

If you have your own SSL certificates, uncomment and configure the SSL sections in the configuration files:

**Nginx:** Edit the `listen 443 ssl` section  
**Apache:** Edit the `<VirtualHost *:443>` section

---

## Firewall Configuration

### Using UFW (Uncomplicated Firewall)

```bash
# Enable firewall
sudo ufw enable

# Allow SSH (important!)
sudo ufw allow 22/tcp

# Allow HTTP
sudo ufw allow 80/tcp

# Allow HTTPS
sudo ufw allow 443/tcp

# Check status
sudo ufw status
```

### Using iptables

```bash
# Allow HTTP
sudo iptables -A INPUT -p tcp --dport 80 -j ACCEPT

# Allow HTTPS
sudo iptables -A INPUT -p tcp --dport 443 -j ACCEPT

# Save rules
sudo iptables-save | sudo tee /etc/iptables/rules.v4
```

---

## Troubleshooting

### Node.js Application Issues

```bash
# Check if app is running
pm2 list

# View application logs
pm2 logs api-caller

# Check Node.js errors
tail -f /var/log/pm2/api-caller-error.log
```

### Redis Connection Issues

```bash
# Check Redis status
sudo systemctl status redis-server

# Test Redis connection
redis-cli ping

# View Redis logs
sudo tail -f /var/log/redis/redis-server.log
```

### Nginx Issues

```bash
# Check Nginx status
sudo systemctl status nginx

# View error logs
sudo tail -f /var/log/nginx/api-caller-error.log

# Test configuration
sudo nginx -t

# Reload Nginx (without downtime)
sudo systemctl reload nginx
```

### Apache Issues

```bash
# Check Apache status
sudo systemctl status apache2

# View error logs
sudo tail -f /var/log/apache2/api-caller-error.log

# Test configuration
sudo apache2ctl configtest

# Reload Apache (without downtime)
sudo systemctl reload apache2
```

### Port Already in Use

```bash
# Check what's using port 3000
sudo lsof -i :3000

# Or with netstat
sudo netstat -tulpn | grep :3000

# Kill the process if needed
sudo kill -9 <PID>
```

### Permission Issues

```bash
# Ensure proper ownership
sudo chown -R $USER:$USER /var/www/api-caller-project

# Ensure proper permissions
sudo chmod -R 755 /var/www/api-caller-project
```

---

## Monitoring and Maintenance

### Log Rotation

Nginx and Apache logs can grow large. Configure log rotation:

```bash
# Edit logrotate configuration
sudo nano /etc/logrotate.d/api-caller
```

Add:

```
/var/log/nginx/api-caller-*.log {
    daily
    rotate 14
    compress
    delaycompress
    notifempty
    create 0640 www-data adm
    sharedscripts
    postrotate
        [ -f /var/run/nginx.pid ] && kill -USR1 `cat /var/run/nginx.pid`
    endscript
}
```

### Performance Monitoring

```bash
# Monitor system resources
htop

# Monitor PM2 processes
pm2 monit

# Check disk space
df -h

# Check memory usage
free -m
```

---

## Security Checklist

- ✅ Firewall configured and enabled
- ✅ SSL/HTTPS configured
- ✅ `.env` file has proper permissions (600)
- ✅ Redis protected with password (if exposed)
- ✅ Regular system updates (`sudo apt update && sudo apt upgrade`)
- ✅ Fail2ban installed to prevent brute force attacks
- ✅ Only necessary ports open
- ✅ Regular backups configured

---

## Quick Reference

### Service Management

```bash
# Nginx
sudo systemctl start nginx
sudo systemctl stop nginx
sudo systemctl restart nginx
sudo systemctl reload nginx

# Apache
sudo systemctl start apache2
sudo systemctl stop apache2
sudo systemctl restart apache2
sudo systemctl reload apache2

# Redis
sudo systemctl start redis-server
sudo systemctl stop redis-server
sudo systemctl restart redis-server

# PM2
pm2 start api-caller
pm2 stop api-caller
pm2 restart api-caller
pm2 reload api-caller
```

---

## Support

For issues specific to:

- **Application**: Check application logs with `pm2 logs`
- **Web Server**: Check Nginx/Apache error logs
- **Redis**: Check Redis logs with `sudo systemctl status redis-server`

For production deployments, consider:

- Load balancing with multiple Node.js instances
- Database connection pooling
- CDN for static assets
- Regular security audits
