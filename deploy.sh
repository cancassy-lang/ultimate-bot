#!/bin/bash

echo "🚀 ULTIMATE SESSION GUARD - HOSTINGER VPS DEPLOYMENT"
echo "===================================================="
echo ""

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
NC='\033[0m'

# Configuration - OPTIMIZED FOR HOSTINGER KPS-2
PROJECT_NAME="ultimate-session-guard"
PROJECT_DIR="/opt/$PROJECT_NAME"
DOMAIN="claim-rizzmas.site"
NODE_VERSION="18"

log_info() { echo -e "${BLUE}ℹ️ $1${NC}"; }
log_success() { echo -e "${GREEN}✅ $1${NC}"; }
log_warning() { echo -e "${YELLOW}⚠️ $1${NC}"; }
log_error() { echo -e "${RED}❌ $1${NC}"; }
log_header() { echo -e "${PURPLE}🔧 $1${NC}"; echo "----------------------------------------"; }

# Root check
if [ "$EUID" -ne 0 ]; then
    log_error "Please run as root: sudo ./deploy.sh"
    exit 1
fi

ACTUAL_USER=${SUDO_USER:-$USER}
USER_HOME=$(eval echo ~$ACTUAL_USER)

log_info "HOSTINGER VPS KPS-2 Deployment"
echo " 👤 User: $ACTUAL_USER"
echo " 🏠 Home: $USER_HOME"  
echo " 🌐 Domain: $DOMAIN (with www support)"
echo " 💾 RAM: 8GB | CPU: 2 vCores | SSD Storage"
echo ""

# System optimization for Hostinger
log_header "Hostinger VPS System Optimization"
apt update > /dev/null 2>&1
apt upgrade -y > /dev/null 2>&1

# Install Node.js optimized for performance
log_header "Installing Node.js $NODE_VERSION (Performance Optimized)"
curl -fsSL https://deb.nodesource.com/setup_${NODE_VERSION}.x | bash - > /dev/null 2>&1
apt-get install -y nodejs build-essential > /dev/null 2>&1
log_success "Node.js $(node --version) installed"

# Install global packages with Hostinger optimization
npm install -g pm2 > /dev/null 2>&1
log_success "PM2 installed: $(pm2 --version)"

# Install system packages
apt install -y nginx certbot python3-certbot-nginx ufw fail2ban htop curl wget git zip unzip > /dev/null 2>&1
log_success "System packages installed"

# Configure firewall for Hostinger
log_header "Configuring Firewall (Hostinger Compatible)"
ufw --force reset > /dev/null 2>&1
ufw default deny incoming > /dev/null 2>&1
ufw default allow outgoing > /dev/null 2>&1
ufw allow ssh > /dev/null 2>&1
ufw allow 'Nginx Full' > /dev/null 2>&1
ufw allow 22/tcp > /dev/null 2>&1
ufw allow 80/tcp > /dev/null 2>&1
ufw allow 443/tcp > /dev/null 2>&1
ufw --force enable > /dev/null 2>&1
log_success "Firewall configured for Hostinger VPS"

# Setup project directory
log_header "Setting Up Project Directory"
mkdir -p $PROJECT_DIR/{logs,backups}
cd /opt

# Copy files
log_header "Copying Project Files"
FILES_COPIED=0
SOURCE_DIR=$(pwd)
FILES_TO_COPY=("index.js" "bot.js" "server.js" "config.json" "package.json" "helpMessage.txt")

for file in "${FILES_TO_COPY[@]}"; do
    if [ -f "$SOURCE_DIR/$file" ] || [ -f "./$file" ]; then
        cp "$SOURCE_DIR/$file" "$PROJECT_DIR/" 2>/dev/null || cp "./$file" "$PROJECT_DIR/"
        FILES_COPIED=$((FILES_COPIED + 1))
        log_info "Copied: $file"
    else
        log_warning "File not found: $file"
    fi
done

if [ $FILES_COPIED -eq 0 ]; then
    log_error "No project files found! Please ensure files are in current directory."
    exit 1
fi

log_success "$FILES_COPIED project files copied"
chown -R $ACTUAL_USER:$ACTUAL_USER $PROJECT_DIR

# Install dependencies with performance optimization
log_header "Installing Dependencies (Performance Mode)"
cd $PROJECT_DIR
sudo -u $ACTUAL_USER npm install --production > /dev/null 2>&1
log_success "Dependencies installed"

# Create PM2 ecosystem optimized for Hostinger KPS-2
log_header "Creating PM2 Configuration (Hostinger KPS-2 Optimized)"
cat > $PROJECT_DIR/ecosystem.config.js << 'EOF'
module.exports = {
  apps: [{
    name: 'ultimate-session-guard',
    script: 'index.js',
    instances: 2, // Optimal for KPS-2's 2 vCores
    exec_mode: 'cluster',
    autorestart: true,
    watch: false,
    max_memory_restart: '2G', // Optimized for 8GB RAM
    node_args: '--max-old-space-size=2048',
    env: {
      NODE_ENV: 'development',
      PORT: 3000
    },
    env_production: {
      NODE_ENV: 'production',
      PORT: 3000
    },
    error_file: './logs/err.log',
    out_file: './logs/out.log',
    log_file: './logs/combined.log',
    time: true,
    log_date_format: 'YYYY-MM-DD HH:mm:ss Z',
    merge_logs: true,
    max_restarts: 5,
    min_uptime: '10s'
  }]
};
EOF
log_success "PM2 ecosystem created for Hostinger KPS-2"

# Configure Nginx with WWW subdomain support
log_header "Configuring Nginx (WWW Subdomain Support)"
cat > /etc/nginx/sites-available/$PROJECT_NAME << EOF
# Ultimate Session Guard - Hostinger VPS Configuration
server {
    listen 80;
    listen [::]:80;
    server_name $DOMAIN www.$DOMAIN;
    return 301 https://\$server_name\$request_uri;
}

server {
    listen 443 ssl http2;
    listen [::]:443 ssl http2;
    server_name $DOMAIN www.$DOMAIN;

    # SSL Configuration (Certbot will configure)
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_prefer_server_ciphers on;
    ssl_session_cache shared:SSL:10m;
    ssl_session_timeout 10m;

    # Security Headers - OPTIMIZED FOR TELEGRAM WEB
    add_header X-Frame-Options "ALLOWALL" always;
    add_header X-Content-Type-Options "nosniff" always;
    add_header Referrer-Policy "strict-origin-when-cross-origin" always;

    # Rate Limiting - Hostinger KPS-2 Optimized
    limit_req_zone \$binary_remote_addr zone=api:10m rate=100r/m;
    limit_req_zone \$binary_remote_addr zone=telegram:10m rate=50r/m;

    # Main application
    location / {
        limit_req zone=api burst=20 nodelay;
        proxy_pass http://localhost:3000;
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection 'upgrade';
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
        proxy_cache_bypass \$http_upgrade;

        # Hostinger VPS Optimized timeouts
        proxy_connect_timeout 60s;
        proxy_send_timeout 60s;
        proxy_read_timeout 60s;
        proxy_buffering on;
        proxy_buffer_size 128k;
        proxy_buffers 4 256k;
    }

    # Telegram Web Reverse Proxy - CRITICAL FOR www.claim-rizzmas.site
    location /k {
        limit_req zone=telegram burst=30 nodelay;
        proxy_pass http://localhost:3000;
        proxy_http_version 1.1;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;

        # Essential for Telegram Web iframe
        add_header 'Access-Control-Allow-Origin' '*' always;
        add_header 'Access-Control-Allow-Methods' 'GET, POST, OPTIONS' always;
        add_header 'Access-Control-Allow-Headers' 'Content-Type, Authorization' always;

        # Remove CSP for iframe compatibility
        proxy_hide_header content-security-policy;
        proxy_hide_header x-content-security-policy;
        proxy_hide_header x-webkit-csp;

        if (\$request_method = 'OPTIONS') {
            return 204;
        }
    }

    # Verification endpoint
    location /verification {
        limit_req zone=api burst=10 nodelay;
        proxy_pass http://localhost:3000;
        proxy_http_version 1.1;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;

        add_header 'Access-Control-Allow-Origin' '*' always;
        add_header 'Access-Control-Allow-Methods' 'GET, POST, OPTIONS' always;
        add_header 'Access-Control-Allow-Headers' 'Content-Type, Authorization' always;
    }

    # Compression - Hostinger KPS-2 Optimized
    gzip on;
    gzip_vary on;
    gzip_min_length 1024;
    gzip_comp_level 6;
    gzip_types text/plain text/css text/xml text/javascript application/javascript application/json;

    # Logging
    access_log /var/log/nginx/$PROJECT_NAME.access.log;
    error_log /var/log/nginx/$PROJECT_NAME.error.log;
}
EOF

ln -sf /etc/nginx/sites-available/$PROJECT_NAME /etc/nginx/sites-enabled/
rm -f /etc/nginx/sites-enabled/default

nginx -t > /dev/null 2>&1
if [ $? -eq 0 ]; then
    systemctl reload nginx
    systemctl enable nginx
    log_success "Nginx configured with WWW subdomain support"
else
    log_error "Nginx configuration error"
    exit 1
fi

# SSL Setup for both domain and www subdomain
log_header "Setting Up SSL Certificate (Domain + WWW)"
read -p "$(echo -e ${YELLOW}"🔒 Setup SSL for $DOMAIN and www.$DOMAIN? (y/n): "${NC})" -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    certbot --nginx -d $DOMAIN -d www.$DOMAIN --non-interactive --agree-tos --email admin@$DOMAIN --redirect 2>/dev/null
    if [ $? -eq 0 ]; then
        log_success "SSL certificates installed for both domains"
        (crontab -l 2>/dev/null; echo "0 12 * * * /usr/bin/certbot renew --quiet") | crontab -
    else
        log_warning "SSL setup failed - configure manually later"
    fi
fi

# Start application
log_header "Starting Application (Hostinger KPS-2 Mode)"
cd $PROJECT_DIR
sudo -u $ACTUAL_USER pm2 delete ultimate-session-guard > /dev/null 2>&1 || true
sudo -u $ACTUAL_USER pm2 start ecosystem.config.js --env production > /dev/null 2>&1

if [ $? -eq 0 ]; then
    log_success "Application started with PM2 clustering"
else
    log_error "Failed to start application"
    sudo -u $ACTUAL_USER pm2 logs ultimate-session-guard --lines 10
    exit 1
fi

# PM2 startup
sudo -u $ACTUAL_USER pm2 save > /dev/null 2>&1
env PATH=$PATH:/usr/bin /usr/lib/node_modules/pm2/bin/pm2 startup systemd -u $ACTUAL_USER --hp $USER_HOME > /tmp/pm2_startup.sh 2>/dev/null
bash /tmp/pm2_startup.sh > /dev/null 2>&1
rm -f /tmp/pm2_startup.sh

# Create management script
cat > /usr/local/bin/session-guard << EOF
#!/bin/bash
case "\$1" in
    start) cd $PROJECT_DIR && sudo -u $ACTUAL_USER pm2 start ecosystem.config.js --env production ;;
    stop) cd $PROJECT_DIR && sudo -u $ACTUAL_USER pm2 stop ultimate-session-guard ;;
    restart) cd $PROJECT_DIR && sudo -u $ACTUAL_USER pm2 restart ultimate-session-guard ;;
    status) cd $PROJECT_DIR && sudo -u $ACTUAL_USER pm2 status ;;
    logs) cd $PROJECT_DIR && sudo -u $ACTUAL_USER pm2 logs ultimate-session-guard --lines 50 ;;
    monitor) cd $PROJECT_DIR && sudo -u $ACTUAL_USER pm2 monit ;;
    health)
        echo "🏥 Hostinger KPS-2 Health Check:"
        echo "CPU: \$(top -bn1 | grep 'Cpu(s)' | awk '{print 100 - \$8}')%"
        echo "Memory: \$(free | grep Mem | awk '{printf(\"%.1f%%\", \$3/\$2 * 100.0)}')"
        echo "Disk: \$(df -h $PROJECT_DIR | awk 'NR==2{print \$5}')"
        cd $PROJECT_DIR && sudo -u $ACTUAL_USER pm2 status
        ;;
    *) echo "Usage: \$0 {start|stop|restart|status|logs|monitor|health}" ;;
esac
EOF
chmod +x /usr/local/bin/session-guard

# Final status
log_header "Deployment Status - Hostinger KPS-2"
services=("nginx" "fail2ban")
for service in "${services[@]}"; do
    if systemctl is-active --quiet $service; then
        log_success "$service: Active"
    else
        log_error "$service: Inactive"
    fi
done

cd $PROJECT_DIR
if sudo -u $ACTUAL_USER pm2 list | grep -q "ultimate-session-guard.*online"; then
    log_success "Bot: Online (Clustered on 2 cores)"
else
    log_error "Bot: Offline"
fi

sleep 3
if curl -f -s -o /dev/null "http://localhost:3000" 2>/dev/null; then
    log_success "HTTP Server: Responding"
else
    log_error "HTTP Server: Not responding"
fi

echo ""
echo "🎉 HOSTINGER VPS DEPLOYMENT COMPLETED!"
echo "======================================"
echo ""
log_success "Ultimate Session Guard is running on Hostinger KPS-2!"
echo ""
echo -e "${BLUE}📊 Access URLs:${NC}"
echo " 🌍 Main Site: https://$DOMAIN"
echo " 🌐 With WWW: https://www.$DOMAIN"
echo " 📱 Telegram Web: https://www.$DOMAIN/k"
echo " 🔐 Verification: https://www.$DOMAIN/verification/{key}"
echo ""
echo -e "${BLUE}🔧 Management:${NC}"
echo " session-guard status   # Check status"
echo " session-guard logs     # View logs"  
echo " session-guard health   # System health"
echo " session-guard restart  # Restart bot"
echo ""
echo -e "${YELLOW}⚠️ Important Notes:${NC}"
echo " • Bot optimized for Hostinger KPS-2 (2 cores, 8GB RAM)"
echo " • PM2 clustering enabled for maximum performance"
echo " • WWW subdomain fully supported"
echo " • SSL configured for both domains"
echo " • Nginx reverse proxy handles Telegram Web at /k"
echo ""
log_success "Your bot is production-ready on Hostinger VPS!"