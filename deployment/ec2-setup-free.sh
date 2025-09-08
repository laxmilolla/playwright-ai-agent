#!/bin/bash

# Free Tier Setup Script for Official Playwright MCP Server
# Optimized for t2.micro (1 vCPU, 1GB RAM)

set -e

echo "🆓 Setting up Official Playwright MCP Server on Free Tier (t2.micro)..."

# Update system (minimal)
sudo apt update

# Install Node.js 18 (required for Playwright MCP Server)
echo "�� Installing Node.js 18..."
curl -fsSL https://deb.nodesource.com/setup_18.x | sudo -E bash -
sudo apt-get install -y nodejs

# Install PM2 for process management
echo "📦 Installing PM2..."
sudo npm install -g pm2

# Create application directory
echo "📁 Creating application directory..."
sudo mkdir -p /opt/playwright-mcp
sudo chown $USER:$USER /opt/playwright-mcp
cd /opt/playwright-mcp

# Clone the official MCP servers repository
echo "�� Cloning official MCP servers..."
git clone https://github.com/modelcontextprotocol/servers.git .

# Install dependencies for Playwright MCP Server
echo "📦 Installing dependencies..."
cd src/playwright
npm install

# Install Playwright browsers (this may take a while on free tier)
echo "🌐 Installing Playwright browsers..."
echo "⚠️  This may take 5-10 minutes on free tier..."
npx playwright install --with-deps

# Create environment file
echo "⚙️  Creating environment configuration..."
cat > .env << EOF
BROWSERLESS_API_KEY=your_browserless_api_key_here
ENVIRONMENT=production
DEBUG=false
PORT=3000
NODE_OPTIONS="--max-old-space-size=512"
EOF

# Create PM2 ecosystem file (optimized for free tier)
echo "⚙️  Creating PM2 configuration..."
cat > ecosystem.config.js << EOF
module.exports = {
  apps: [{
    name: 'playwright-mcp',
    script: 'dist/index.js',
    cwd: '/opt/playwright-mcp/src/playwright',
    env: {
      NODE_ENV: 'production',
      PORT: 3000,
      NODE_OPTIONS: '--max-old-space-size=512'
    },
    instances: 1,
    autorestart: true,
    watch: false,
    max_memory_restart: '400M',  // Restart if memory exceeds 400MB
    error_file: '/var/log/pm2/playwright-mcp-error.log',
    out_file: '/var/log/pm2/playwright-mcp-out.log',
    log_file: '/var/log/pm2/playwright-mcp.log'
  }]
};
EOF

# Create log directory
echo "📁 Creating log directory..."
sudo mkdir -p /var/log/pm2
sudo chown $USER:$USER /var/log/pm2

# Build the Playwright MCP Server
echo "🔨 Building Playwright MCP Server..."
npm run build

# Create health check endpoint
echo "🏥 Creating health check endpoint..."
cat > health.js << 'EOF'
const express = require('express');
const app = express();
const port = 3001;

app.get('/health', (req, res) => {
  res.json({ 
    status: 'healthy', 
    timestamp: new Date().toISOString(),
    memory: process.memoryUsage(),
    uptime: process.uptime()
  });
});

app.listen(port, () => {
  console.log(`Health check server running on port ${port}`);
});
EOF

# Start health check server
echo "🏥 Starting health check server..."
node health.js &
HEALTH_PID=$!

# Start with PM2
echo "🚀 Starting Playwright MCP Server with PM2..."
pm2 start ecosystem.config.js
pm2 save
pm2 startup

# Configure firewall
echo "🔒 Configuring firewall..."
sudo ufw allow 3000/tcp
sudo ufw allow 3001/tcp
sudo ufw --force enable

# Create status check script
echo "📝 Creating status check script..."
cat > /opt/check-status.sh << 'EOF'
#!/bin/bash
echo "=== Playwright MCP Server Status ==="
echo "PM2 Status:"
pm2 status
echo ""
echo "Memory Usage:"
free -h
echo ""
echo "Disk Usage:"
df -h /
echo ""
echo "Health Check:"
curl -s http://localhost:3001/health | jq .
EOF

chmod +x /opt/check-status.sh

# Wait for services to start
echo "⏳ Waiting for services to start..."
sleep 10

# Test the server
echo "�� Testing Playwright MCP Server..."
if curl -s http://localhost:3000/health > /dev/null; then
    echo "✅ Playwright MCP Server is running!"
else
    echo "⚠️  Playwright MCP Server may still be starting..."
fi

# Kill health check server
kill $HEALTH_PID 2>/dev/null || true

echo ""
echo "✅ Free Tier Playwright MCP Server setup complete!"
echo ""
echo "�� Server Information:"
echo "  Main Server: http://$(curl -s ifconfig.me):3000"
echo "  Health Check: http://$(curl -s ifconfig.me):3001/health"
echo ""
echo "🛠️  Management Commands:"
echo "  Check status: /opt/check-status.sh"
echo "  PM2 status: pm2 status"
echo "  PM2 logs: pm2 logs playwright-mcp"
echo "  Restart: pm2 restart playwright-mcp"
echo ""
echo "💰 Cost: FREE (AWS Free Tier)"
echo "⚠️  Note: t2.micro has limited resources, may be slower"