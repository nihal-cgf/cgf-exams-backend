#!/bin/bash

###############################################################################
# Deployment Script for API Caller Project
# 
# This script automates the deployment process including:
# - Git pull
# - Dependency installation
# - PM2 restart
# 
# Usage:
#   ./deploy.sh [environment]
#   ./deploy.sh production
#   ./deploy.sh staging
###############################################################################

set -e  # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Default environment
ENVIRONMENT="${1:-production}"

# Script directory
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}API Caller Project Deployment${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""

# Check if running from correct directory
if [ ! -f "$PROJECT_DIR/package.json" ]; then
    echo -e "${RED}Error: package.json not found. Are you in the correct directory?${NC}"
    exit 1
fi

cd "$PROJECT_DIR"

# Function to print section headers
print_section() {
    echo ""
    echo -e "${YELLOW}>>> $1${NC}"
}

# Function to print success
print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

# Function to print error and exit
print_error() {
    echo -e "${RED}✗ Error: $1${NC}"
    exit 1
}

# Check if PM2 is installed
if ! command -v pm2 &> /dev/null; then
    print_error "PM2 is not installed. Install it with: npm install -g pm2"
fi

# Confirm deployment
echo -e "Environment: ${GREEN}$ENVIRONMENT${NC}"
echo -e "Project Directory: ${GREEN}$PROJECT_DIR${NC}"
echo ""
read -p "Continue with deployment? (y/N): " -n 1 -r
echo ""

if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "Deployment cancelled."
    exit 0
fi

# Backup current .env file
print_section "Backing up configuration"
if [ -f ".env" ]; then
    cp .env .env.backup
    print_success "Environment file backed up to .env.backup"
else
    echo -e "${YELLOW}Warning: No .env file found${NC}"
fi

# Pull latest code
print_section "Pulling latest code from Git"
git fetch --all
CURRENT_BRANCH=$(git rev-parse --abbrev-ref HEAD)
echo "Current branch: $CURRENT_BRANCH"

if git pull origin "$CURRENT_BRANCH"; then
    print_success "Code updated successfully"
else
    print_error "Failed to pull latest code"
fi

# Show what changed
COMMIT_MSG=$(git log -1 --pretty=format:"%h - %s (%an)")
echo "Latest commit: $COMMIT_MSG"

# Install/Update dependencies
print_section "Installing dependencies"
if npm install --production; then
    print_success "Dependencies installed"
else
    print_error "Failed to install dependencies"
fi

# Check if .env exists
print_section "Checking environment configuration"
if [ ! -f ".env" ]; then
    echo -e "${YELLOW}Warning: .env file not found!${NC}"
    if [ -f ".env.backup" ]; then
        cp .env.backup .env
        print_success "Restored .env from backup"
    elif [ -f ".env.example" ]; then
        echo -e "${YELLOW}Please configure .env file before starting the application${NC}"
        echo "You can copy from .env.example: cp .env.example .env"
    fi
else
    print_success ".env file exists"
fi

# Check if Redis is running
print_section "Checking Redis connection"
if redis-cli ping > /dev/null 2>&1; then
    print_success "Redis is running"
else
    echo -e "${YELLOW}Warning: Redis is not responding. Make sure Redis is running.${NC}"
fi

# Check if PM2 app is running
print_section "Checking PM2 status"
if pm2 list | grep -q "api-caller"; then
    PM2_ACTION="reload"
    echo "App is currently running - will reload"
else
    PM2_ACTION="start"
    echo "App is not running - will start"
fi

# Restart/Start with PM2
print_section "Managing PM2 process"
if [ "$PM2_ACTION" == "reload" ]; then
    # Zero-downtime reload
    if pm2 reload api-caller; then
        print_success "Application reloaded successfully"
    else
        echo -e "${YELLOW}Reload failed, trying restart...${NC}"
        if pm2 restart api-caller; then
            print_success "Application restarted successfully"
        else
            print_error "Failed to restart application"
        fi
    fi
else
    # Start fresh
    if [ -f "server-scripts/ecosystem.config.js" ]; then
        if pm2 start server-scripts/ecosystem.config.js --env "$ENVIRONMENT"; then
            print_success "Application started with ecosystem config"
        else
            print_error "Failed to start application"
        fi
    else
        if pm2 start index.js --name api-caller; then
            print_success "Application started"
        else
            print_error "Failed to start application"
        fi
    fi
fi

# Save PM2 process list
pm2 save > /dev/null 2>&1

# Display app status
print_section "Application Status"
pm2 list | grep api-caller

# Health check
print_section "Running health check"
sleep 3  # Wait for app to start

# Get port from .env or use default
PORT=$(grep "^PORT=" .env 2>/dev/null | cut -d '=' -f2 || echo "3000")

if curl -s -f "http://localhost:$PORT/exams" > /dev/null 2>&1; then
    print_success "Health check passed - Application is responding"
else
    echo -e "${YELLOW}Warning: Health check failed. Check logs with: pm2 logs api-caller${NC}"
fi

# Show recent logs
print_section "Recent Logs (last 10 lines)"
pm2 logs api-caller --lines 10 --nostream

# Summary
echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Deployment Complete!${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo "Useful commands:"
echo "  View logs:      pm2 logs api-caller"
echo "  Monitor:        pm2 monit"
echo "  Restart:        pm2 restart api-caller"
echo "  Stop:           pm2 stop api-caller"
echo "  Application:    http://localhost:$PORT"
echo ""

# Cleanup old backups (keep last 5)
if ls .env.backup* 1> /dev/null 2>&1; then
    BACKUP_COUNT=$(ls -1 .env.backup* | wc -l)
    if [ "$BACKUP_COUNT" -gt 5 ]; then
        ls -t .env.backup* | tail -n +6 | xargs rm -f
        echo "Cleaned up old .env backups"
    fi
fi

exit 0

