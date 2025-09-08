#!/bin/bash

# Deploy MCP Proxy Server to EC2
# Usage: ./deploy-mcp-proxy.sh <EC2_IP> <KEY_FILE>

set -e

EC2_IP=${1:-"98.80.194.65"}
KEY_FILE=${2:-"mcp-playwright-key-final.pem"}

echo "Ì∫Ä Deploying MCP Proxy Server to EC2: $EC2_IP"

# Copy files to EC2
echo "Ì≥Å Copying files to EC2..."
scp -i "$KEY_FILE" mcp-proxy-server.js package.json ubuntu@$EC2_IP:~/

# Install dependencies and start server
echo "Ì≥¶ Installing dependencies and starting server..."
ssh -i "$KEY_FILE" ubuntu@$EC2_IP << 'ENDSSH'
    # Install Node.js if not already installed
    if ! command -v node &> /dev/null; then
        curl -fsSL https://deb.nodesource.com/setup_18.x | sudo -E bash -
        sudo apt-get install -y nodejs
    fi
    
    # Install dependencies
    npm install
    
    # Stop existing proxy server if running
    pkill -f mcp-proxy-server || true
    
    # Start the proxy server
    nohup node mcp-proxy-server.js > mcp-proxy.log 2>&1 &
    
    echo "‚úÖ MCP Proxy Server started on port 4000"
    echo "ÔøΩÔøΩ Check logs: tail -f mcp-proxy.log"
ENDSSH

echo "‚úÖ Deployment complete!"
echo "Ìºê Proxy server should be running on: http://$EC2_IP:4000"
echo "ÔøΩÔøΩ Health check: curl http://$EC2_IP:4000/api/health"
