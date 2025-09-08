#!/bin/bash

# Free Tier EC2 Deployment for Playwright MCP Server
# Uses t2.micro instance (FREE for 12 months if eligible)

set -e

echo "🆓 Free Tier EC2 Deployment for Playwright MCP Server"
echo "====================================================="

# Configuration
STACK_NAME="playwright-mcp-free"
REGION="us-east-1"
KEY_PAIR_NAME="mcp-playwright-key"
INSTANCE_TYPE="t2.micro"  # FREE TIER

echo ""
echo "💰 Cost: FREE (if eligible for AWS Free Tier)"
echo "⏱️  Duration: 12 months free"
echo "🖥️  Instance: t2.micro (1 vCPU, 1GB RAM)"
echo "⚠️  Note: May be slower than larger instances"
echo ""

# Check if key pair exists
echo "🔑 Checking for EC2 key pair..."
if ! aws ec2 describe-key-pairs --key-names "$KEY_PAIR_NAME" --region "$REGION" >/dev/null 2>&1; then
    echo "❌ Key pair '$KEY_PAIR_NAME' not found!"
    echo ""
    echo "Creating key pair..."
    aws ec2 create-key-pair --key-name "$KEY_PAIR_NAME" --region "$REGION" --query 'KeyMaterial' --output text > "$KEY_PAIR_NAME.pem"
    chmod 400 "$KEY_PAIR_NAME.pem"
    echo "✅ Key pair created: $KEY_PAIR_NAME.pem"
fi

# Deploy CloudFormation stack
echo ""
echo "📦 Deploying CloudFormation stack..."
aws cloudformation deploy \
    --template-file ec2-cloudformation-free.yaml \
    --stack-name "$STACK_NAME" \
    --region "$REGION" \
    --parameter-overrides \
        KeyPairName="$KEY_PAIR_NAME" \
        InstanceType="$INSTANCE_TYPE" \
    --capabilities CAPABILITY_IAM

# Get stack outputs
echo ""
echo "📋 Getting stack outputs..."
OUTPUTS=$(aws cloudformation describe-stacks \
    --stack-name "$STACK_NAME" \
    --region "$REGION" \
    --query 'Stacks[0].Outputs')

# Extract values
INSTANCE_ID=$(echo "$OUTPUTS" | jq -r '.[] | select(.OutputKey=="PlaywrightMCPInstanceId") | .OutputValue')
PUBLIC_IP=$(echo "$OUTPUTS" | jq -r '.[] | select(.OutputKey=="PlaywrightMCPPublicIP") | .OutputValue')
ENDPOINT=$(echo "$OUTPUTS" | jq -r '.[] | select(.OutputKey=="PlaywrightMCPEndpoint") | .OutputValue')
SETUP_BUCKET=$(echo "$OUTPUTS" | jq -r '.[] | select(.OutputKey=="SetupScriptBucket") | .OutputValue')

echo "✅ Deployment complete!"
echo ""
echo "�� Deployment Summary:"
echo "  Instance ID: $INSTANCE_ID"
echo "  Public IP: $PUBLIC_IP"
echo "  Endpoint: $ENDPOINT"
echo "  Setup Bucket: $SETUP_BUCKET"
echo ""

# Wait for instance to be running
echo "⏳ Waiting for instance to be ready..."
aws ec2 wait instance-running --instance-ids "$INSTANCE_ID" --region "$REGION"

# Upload setup script
echo "📤 Uploading setup script to S3..."
aws s3 cp ec2-setup-free.sh "s3://$SETUP_BUCKET/ec2-setup-free.sh"

# Wait a bit for instance to be fully ready
echo "⏳ Waiting for instance to be fully ready..."
sleep 60

# Run setup script
echo "🔄 Running setup script on EC2..."
COMMAND_ID=$(aws ssm send-command \
    --instance-ids "$INSTANCE_ID" \
    --document-name "AWS-RunShellScript" \
    --parameters 'commands=["aws s3 cp s3://'$SETUP_BUCKET'/ec2-setup-free.sh /tmp/ec2-setup-free.sh && chmod +x /tmp/ec2-setup-free.sh && /tmp/ec2-setup-free.sh"]' \
    --region "$REGION" \
    --query 'Command.CommandId' \
    --output text)

echo "✅ Setup command sent: $COMMAND_ID"
echo ""
echo "🎉 Free Tier EC2 deployment initiated!"
echo ""
echo "📝 Next Steps:"
echo "1. Wait 5-10 minutes for setup to complete"
echo "2. Check setup progress:"
echo "   aws ssm get-command-invocation --command-id $COMMAND_ID --instance-id $INSTANCE_ID --region $REGION"
echo ""
echo "3. Test the endpoint:"
echo "   curl $ENDPOINT/health"
echo ""
echo "4. SSH into instance (if needed):"
echo "   ssh -i $KEY_PAIR_NAME.pem ubuntu@$PUBLIC_IP"
echo ""
echo "💰 Cost: FREE (AWS Free Tier)"
echo "🛑 To stop instance: aws ec2 stop-instances --instance-ids $INSTANCE_ID"
echo "�� To start again: aws ec2 start-instances --instance-ids $INSTANCE_ID"