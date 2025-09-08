#!/bin/bash

# Simple Free Tier Deployment Script
set -e

echo "🆓 Deploying Playwright MCP Server on AWS Free Tier"
echo "=================================================="

# Make scripts executable
chmod +x free-tier-deployment.sh
chmod +x ec2-setup-free.sh

# Run the deployment
./free-tier-deployment.sh

echo ""
echo "🎉 Free Tier deployment complete!"
echo ""
echo "�� What happens next:"
echo "1. EC2 instance is launching (t2.micro - FREE)"
echo "2. Setup script is running (5-10 minutes)"
echo "3. Playwright MCP Server will be available"
echo ""
echo "�� Cost: $0 (AWS Free Tier)"
echo "⏱️  Setup time: 5-10 minutes"
echo ""
echo "🛑 To stop instance and save costs:"
echo "   aws ec2 stop-instances --instance-ids <INSTANCE_ID>"