# Server Scripts

This directory contains server configuration files and deployment scripts for the API Caller Project.

## 📁 Files Overview

### Configuration Files

| File                  | Description                        | Usage                               |
| --------------------- | ---------------------------------- | ----------------------------------- |
| `nginx.conf`          | Nginx reverse proxy configuration  | Production web server (recommended) |
| `apache.conf`         | Apache reverse proxy configuration | Alternative to Nginx                |
| `ecosystem.config.js` | PM2 process manager configuration  | Node.js process management          |

### Documentation

| File             | Description                                |
| ---------------- | ------------------------------------------ |
| `SETUP_GUIDE.md` | Complete server setup and deployment guide |
| `README.md`      | This file - Quick reference                |

---

## 🚀 Quick Start

### Option 1: Using Nginx (Recommended)

```bash
# 1. Install and start with PM2
pm2 start ecosystem.config.js --env production

# 2. Copy Nginx config
sudo cp nginx.conf /etc/nginx/sites-available/api-caller

# 3. Enable and restart
sudo ln -s /etc/nginx/sites-available/api-caller /etc/nginx/sites-enabled/
sudo nginx -t
sudo systemctl restart nginx
```

### Option 2: Using Apache

```bash
# 1. Install and start with PM2
pm2 start ecosystem.config.js --env production

# 2. Copy Apache config
sudo cp apache.conf /etc/apache2/sites-available/api-caller.conf

# 3. Enable modules and site
sudo a2enmod proxy proxy_http headers rewrite
sudo a2ensite api-caller.conf
sudo apache2ctl configtest
sudo systemctl restart apache2
```

---

## 📋 Configuration Checklist

Before deploying, update these settings:

### In `nginx.conf` or `apache.conf`:

- [ ] Replace `your-domain.com` with your actual domain
- [ ] Configure SSL certificates (if using HTTPS)
- [ ] Adjust log file paths if needed
- [ ] Set appropriate `client_max_body_size` / `LimitRequestBody`

### In `ecosystem.config.js`:

- [ ] Set appropriate `instances` count
- [ ] Configure `max_memory_restart` based on your server
- [ ] Update deployment settings (if using PM2 deploy)
- [ ] Create `logs` directory: `mkdir -p logs`

### In main `.env` file:

- [ ] Set all required environment variables
- [ ] Use production-ready credentials
- [ ] Configure Redis connection

---

## 🔧 Common Tasks

### Start Application

```bash
# Using PM2
pm2 start ecosystem.config.js --env production

# Or directly
pm2 start ../index.js --name api-caller
```

### View Logs

```bash
# PM2 logs
pm2 logs api-caller

# Nginx logs
sudo tail -f /var/log/nginx/api-caller-error.log

# Apache logs
sudo tail -f /var/log/apache2/api-caller-error.log
```

### Restart Services

```bash
# Restart Node.js app
pm2 restart api-caller

# Restart Nginx
sudo systemctl restart nginx

# Restart Apache
sudo systemctl restart apache2
```

### Update Application

```bash
# 1. Pull latest code
git pull

# 2. Install dependencies
npm install

# 3. Restart with PM2 (zero-downtime)
pm2 reload api-caller
```

---

## 🌐 Web Server Comparison

| Feature       | Nginx                | Apache          |
| ------------- | -------------------- | --------------- |
| Performance   | ⭐⭐⭐⭐⭐ Excellent | ⭐⭐⭐⭐ Good   |
| Memory Usage  | ⭐⭐⭐⭐⭐ Very Low  | ⭐⭐⭐ Moderate |
| Configuration | Simple               | More complex    |
| Static Files  | Excellent            | Good            |
| Ease of Use   | ⭐⭐⭐⭐             | ⭐⭐⭐⭐⭐      |
| Documentation | Extensive            | Very Extensive  |
| .htaccess     | ❌ No                | ✅ Yes          |

**Recommendation:** Use **Nginx** for better performance and lower memory usage.

---

## 🔐 SSL/HTTPS Setup

### Quick SSL with Let's Encrypt

**For Nginx:**

```bash
sudo certbot --nginx -d your-domain.com -d www.your-domain.com
```

**For Apache:**

```bash
sudo certbot --apache -d your-domain.com -d www.your-domain.com
```

Certificates will auto-renew. Test with:

```bash
sudo certbot renew --dry-run
```

---

## 🛠️ Troubleshooting

### Port 3000 Already in Use

```bash
# Find process
sudo lsof -i :3000

# Kill if needed
sudo kill -9 <PID>
```

### Nginx/Apache Not Starting

```bash
# Check configuration
sudo nginx -t
sudo apache2ctl configtest

# Check ports
sudo netstat -tulpn | grep :80
sudo netstat -tulpn | grep :443
```

### PM2 App Crashed

```bash
# View logs
pm2 logs api-caller

# Restart
pm2 restart api-caller

# Check status
pm2 status
```

### Redis Connection Failed

```bash
# Check Redis
sudo systemctl status redis-server

# Test connection
redis-cli ping

# Restart Redis
sudo systemctl restart redis-server
```

---

## 📚 Additional Resources

- **Full Setup Guide:** Read `SETUP_GUIDE.md` for detailed instructions
- **Nginx Docs:** https://nginx.org/en/docs/
- **Apache Docs:** https://httpd.apache.org/docs/
- **PM2 Docs:** https://pm2.keymetrics.io/docs/
- **Let's Encrypt:** https://letsencrypt.org/

---

## 🚨 Production Checklist

Before going live:

- [ ] All environment variables set in `.env`
- [ ] Redis installed and running
- [ ] PM2 configured and app running
- [ ] Web server (Nginx/Apache) configured
- [ ] SSL certificate installed (HTTPS)
- [ ] Firewall configured (ports 80, 443)
- [ ] Domain DNS pointed to server
- [ ] Logs directory created and writable
- [ ] Regular backups configured
- [ ] Monitoring setup (optional: PM2 Plus, New Relic, etc.)
- [ ] Rate limiting configured (optional)
- [ ] CDN setup for static assets (optional)

---

## 📞 Support

For issues:

1. Check logs (`pm2 logs`, Nginx/Apache error logs)
2. Review `SETUP_GUIDE.md` troubleshooting section
3. Verify all configuration files have correct settings
4. Ensure all prerequisites are installed and running

---

## 📝 Notes

- Default port: 3000 (change in `.env` if needed)
- PM2 saves process list: `pm2 save`
- PM2 auto-start on boot: `pm2 startup`
- Keep server and dependencies updated regularly
- Monitor disk space and memory usage
