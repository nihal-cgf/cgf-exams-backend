#!/bin/bash

###############################################################################
# Status Check Script for API Caller Project
# 
# This script checks the status of all components:
# - Node.js application (PM2)
# - Redis
# - Web server (Nginx/Apache)
# - Application endpoints
# 
# Usage:
#   ./status.sh
###############################################################################

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Symbols
CHECK="${GREEN}✓${NC}"
CROSS="${RED}✗${NC}"
WARN="${YELLOW}⚠${NC}"

# Get project directory
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

# Get port from .env or use default
if [ -f "$PROJECT_DIR/.env" ]; then
    PORT=$(grep "^PORT=" "$PROJECT_DIR/.env" | cut -d '=' -f2 || echo "3000")
else
    PORT="3000"
fi

echo ""
echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}   API Caller Project Status Check${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""

# Function to check service
check_service() {
    local service=$1
    local check_command=$2
    
    if eval "$check_command" > /dev/null 2>&1; then
        echo -e "$CHECK $service is ${GREEN}running${NC}"
        return 0
    else
        echo -e "$CROSS $service is ${RED}not running${NC}"
        return 1
    fi
}

# Function to check port
check_port() {
    local port=$1
    local service=$2
    
    if lsof -Pi :$port -sTCP:LISTEN -t > /dev/null 2>&1 || netstat -tuln 2>/dev/null | grep -q ":$port "; then
        echo -e "$CHECK Port $port ($service) is ${GREEN}listening${NC}"
        return 0
    else
        echo -e "$CROSS Port $port ($service) is ${RED}not listening${NC}"
        return 1
    fi
}

# System Information
echo -e "${YELLOW}System Information:${NC}"
echo "  Hostname:  $(hostname)"
echo "  Date:      $(date)"
echo "  Uptime:    $(uptime -p 2>/dev/null || uptime)"
echo ""

# Check Node.js
echo -e "${YELLOW}Node.js:${NC}"
if command -v node &> /dev/null; then
    NODE_VERSION=$(node --version)
    echo -e "$CHECK Node.js version: ${GREEN}$NODE_VERSION${NC}"
else
    echo -e "$CROSS Node.js is ${RED}not installed${NC}"
fi
echo ""

# Check PM2
echo -e "${YELLOW}PM2 Process Manager:${NC}"
if command -v pm2 &> /dev/null; then
    PM2_VERSION=$(pm2 --version)
    echo -e "$CHECK PM2 version: ${GREEN}$PM2_VERSION${NC}"
    
    if pm2 list 2>/dev/null | grep -q "api-caller"; then
        echo -e "$CHECK api-caller process is ${GREEN}running${NC}"
        
        # Get process details
        PM2_STATUS=$(pm2 jlist 2>/dev/null | grep -A 10 "api-caller" | grep "status" | cut -d'"' -f4)
        PM2_CPU=$(pm2 jlist 2>/dev/null | grep -A 10 "api-caller" | grep "cpu" | grep -oP '\d+')
        PM2_MEM=$(pm2 jlist 2>/dev/null | grep -A 10 "api-caller" | grep "memory" | grep -oP '\d+')
        
        if [ ! -z "$PM2_STATUS" ]; then
            echo "  Status:  $PM2_STATUS"
        fi
        if [ ! -z "$PM2_CPU" ]; then
            echo "  CPU:     ${PM2_CPU}%"
        fi
        if [ ! -z "$PM2_MEM" ] && [ "$PM2_MEM" -gt 0 ]; then
            PM2_MEM_MB=$((PM2_MEM / 1024 / 1024))
            echo "  Memory:  ${PM2_MEM_MB}MB"
        fi
    else
        echo -e "$CROSS api-caller process is ${RED}not running${NC}"
    fi
else
    echo -e "$CROSS PM2 is ${RED}not installed${NC}"
fi
echo ""

# Check Redis
echo -e "${YELLOW}Redis:${NC}"
if command -v redis-cli &> /dev/null; then
    if redis-cli ping 2>/dev/null | grep -q "PONG"; then
        echo -e "$CHECK Redis is ${GREEN}running${NC}"
        REDIS_VERSION=$(redis-cli --version | cut -d ' ' -f2)
        echo "  Version: $REDIS_VERSION"
        
        # Get Redis info
        REDIS_MEMORY=$(redis-cli info memory 2>/dev/null | grep "used_memory_human:" | cut -d':' -f2 | tr -d '\r')
        REDIS_CLIENTS=$(redis-cli info clients 2>/dev/null | grep "connected_clients:" | cut -d':' -f2 | tr -d '\r')
        
        if [ ! -z "$REDIS_MEMORY" ]; then
            echo "  Memory:  $REDIS_MEMORY"
        fi
        if [ ! -z "$REDIS_CLIENTS" ]; then
            echo "  Clients: $REDIS_CLIENTS"
        fi
    else
        echo -e "$CROSS Redis is ${RED}not responding${NC}"
    fi
else
    echo -e "$WARN Redis CLI ${YELLOW}not found${NC}"
fi
echo ""

# Check Nginx
echo -e "${YELLOW}Nginx:${NC}"
if command -v nginx &> /dev/null; then
    if systemctl is-active --quiet nginx 2>/dev/null || service nginx status 2>/dev/null | grep -q "running"; then
        echo -e "$CHECK Nginx is ${GREEN}running${NC}"
        NGINX_VERSION=$(nginx -v 2>&1 | cut -d'/' -f2)
        echo "  Version: $NGINX_VERSION"
    else
        echo -e "$CROSS Nginx is ${RED}not running${NC}"
    fi
else
    echo -e "$WARN Nginx is ${YELLOW}not installed${NC}"
fi
echo ""

# Check Apache
echo -e "${YELLOW}Apache:${NC}"
if command -v apache2 &> /dev/null || command -v httpd &> /dev/null; then
    if systemctl is-active --quiet apache2 2>/dev/null || systemctl is-active --quiet httpd 2>/dev/null; then
        echo -e "$CHECK Apache is ${GREEN}running${NC}"
        if command -v apache2 &> /dev/null; then
            APACHE_VERSION=$(apache2 -v 2>/dev/null | head -n1 | cut -d' ' -f3)
        else
            APACHE_VERSION=$(httpd -v 2>/dev/null | head -n1 | cut -d' ' -f3)
        fi
        echo "  Version: $APACHE_VERSION"
    else
        echo -e "$CROSS Apache is ${RED}not running${NC}"
    fi
else
    echo -e "$WARN Apache is ${YELLOW}not installed${NC}"
fi
echo ""

# Check Ports
echo -e "${YELLOW}Port Status:${NC}"
check_port 3000 "Node.js"
check_port 6379 "Redis"
check_port 80 "HTTP"
check_port 443 "HTTPS"
echo ""

# Check Application Endpoints
echo -e "${YELLOW}Application Health:${NC}"
if curl -s -f "http://localhost:$PORT/exams" > /dev/null 2>&1; then
    echo -e "$CHECK GET /exams endpoint is ${GREEN}responding${NC}"
else
    echo -e "$CROSS GET /exams endpoint is ${RED}not responding${NC}"
fi

# Test with sample data
TEST_DATA='{"examId":"35d289c3-31c5-4977-bd47-8980db3aeae3","studentId":"test","mobileNumber":"1234567890","studentName":"Test User"}'
if curl -s -X POST "http://localhost:$PORT/exam-link" \
    -H "Content-Type: application/json" \
    -d "$TEST_DATA" > /dev/null 2>&1; then
    echo -e "$CHECK POST /exam-link endpoint is ${GREEN}responding${NC}"
else
    echo -e "$WARN POST /exam-link endpoint ${YELLOW}may not be responding${NC} (could be validation)"
fi
echo ""

# Disk Space
echo -e "${YELLOW}Disk Space:${NC}"
df -h / | tail -1 | awk '{
    used=$5
    gsub(/%/, "", used)
    if (used > 90)
        printf "  '"$CROSS"' Root: %s used (%.1f GB free)\n", $5, $4
    else if (used > 80)
        printf "  '"$WARN"' Root: %s used (%.1f GB free)\n", $5, $4
    else
        printf "  '"$CHECK"' Root: %s used (%.1f GB free)\n", $5, $4
}'
echo ""

# Memory Usage
echo -e "${YELLOW}Memory Usage:${NC}"
free -h | awk 'NR==2{
    used=$3
    total=$2
    gsub(/Gi?/, "", used)
    gsub(/Gi?/, "", total)
    percent = (used/total)*100
    if (percent > 90)
        printf "  '"$CROSS"' Memory: %.1f%% used (%s / %s)\n", percent, $3, $2
    else if (percent > 80)
        printf "  '"$WARN"' Memory: %.1f%% used (%s / %s)\n", percent, $3, $2
    else
        printf "  '"$CHECK"' Memory: %.1f%% used (%s / %s)\n", percent, $3, $2
}'
echo ""

# Recent Logs
echo -e "${YELLOW}Recent Errors (last 5):${NC}"
if [ -f "$PROJECT_DIR/logs/error.log" ]; then
    ERROR_COUNT=$(wc -l < "$PROJECT_DIR/logs/error.log" 2>/dev/null || echo "0")
    if [ "$ERROR_COUNT" -gt 0 ]; then
        echo -e "$WARN Found $ERROR_COUNT error log entries"
        tail -5 "$PROJECT_DIR/logs/error.log" 2>/dev/null | sed 's/^/  /'
    else
        echo -e "$CHECK No errors in log file"
    fi
else
    echo -e "$WARN No error log file found"
fi
echo ""

# Summary
echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}   Quick Actions${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""
echo "View live logs:     pm2 logs api-caller"
echo "Restart app:        pm2 restart api-caller"
echo "Monitor processes:  pm2 monit"
echo "Check app:          curl http://localhost:$PORT/exams"
echo ""

exit 0

