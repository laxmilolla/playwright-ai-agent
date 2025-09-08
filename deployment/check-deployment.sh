#!/bin/bash

# Check deployment status
STACK_NAME="playwright-mcp-free"
REGION="us-east-1"

echo "🔍 Checking deployment status..."

# Get stack outputs
OUTPUTS=$(aws cloudformation describe-stacks \
    --stack-name "$STACK_NAME" \
    --region "$REGION" \
    --query 'Stacks[0].Outputs' 2>/dev/null)

if [ $? -eq 0 ]; then
    INSTANCE_ID=$(echo "$OUTPUTS" | jq -r '.[] | select(.OutputKey=="PlaywrightMCPInstanceId") | .OutputValue')
    PUBLIC_IP=$(echo "$OUTPUTS" | jq -r '.[] | select(.OutputKey=="PlaywrightMCPPublicIP") | .OutputValue')
    ENDPOINT=$(echo "$OUTPUTS" | jq -r '.[] | select(.OutputKey=="PlaywrightMCPEndpoint") | .OutputValue')
    
    echo "✅ Stack deployed successfully!"
    echo "  Instance ID: $INSTANCE_ID"
    echo "  Public IP: $PUBLIC_IP"
    echo "  Endpoint: $ENDPOINT"
    echo ""
    
    # Check instance status
    INSTANCE_STATE=$(aws ec2 describe-instances \
        --instance-ids "$INSTANCE_ID" \
        --region "$REGION" \
        --query 'Reservations[0].Instances[0].State.Name' \
        --output text)
    
    echo "��️  Instance Status: $INSTANCE_STATE"
    
    if [ "$INSTANCE_STATE" = "running" ]; then
        echo "🧪 Testing endpoint..."
        if curl -s "$ENDPOINT/health" > /dev/null; then
            echo "✅ Playwright MCP Server is responding!"
        else
            echo "⏳ Server may still be starting up..."
        fi
    fi
else
    echo "❌ Stack not found or not deployed yet"
fi