# PowerShell version of the deployment script

Write-Host "🆓 Deploying Playwright MCP Server on AWS Free Tier" -ForegroundColor Green
Write-Host "==================================================" -ForegroundColor Green

# Configuration
$STACK_NAME = "playwright-mcp-free"
$REGION = "us-east-1"
$KEY_PAIR_NAME = "mcp-playwright-key"
$INSTANCE_TYPE = "t2.micro"

Write-Host ""
Write-Host "💰 Cost: FREE (if eligible for AWS Free Tier)" -ForegroundColor Yellow
Write-Host "⏱️  Duration: 12 months free" -ForegroundColor Yellow
Write-Host "🖥️  Instance: t2.micro (1 vCPU, 1GB RAM)" -ForegroundColor Yellow
Write-Host "⚠️  Note: May be slower than larger instances" -ForegroundColor Yellow
Write-Host ""

# Check if key pair exists
Write-Host "🔑 Checking for EC2 key pair..." -ForegroundColor Cyan
try {
    $null = aws ec2 describe-key-pairs --key-names $KEY_PAIR_NAME --region $REGION 2>$null
    Write-Host "✅ Key pair exists" -ForegroundColor Green
} catch {
    Write-Host "❌ Key pair not found! Creating..." -ForegroundColor Red
    aws ec2 create-key-pair --key-name $KEY_PAIR_NAME --region $REGION --query 'KeyMaterial' --output text | Out-File -FilePath "$KEY_PAIR_NAME.pem" -Encoding ASCII
    Write-Host "✅ Key pair created: $KEY_PAIR_NAME.pem" -ForegroundColor Green
}

# Deploy CloudFormation stack
Write-Host ""
Write-Host "📦 Deploying CloudFormation stack..." -ForegroundColor Cyan
aws cloudformation deploy --template-file ec2-cloudformation-free.yaml --stack-name $STACK_NAME --region $REGION --parameter-overrides KeyPairName=$KEY_PAIR_NAME InstanceType=$INSTANCE_TYPE --capabilities CAPABILITY_IAM

# Get stack outputs
Write-Host ""
Write-Host "📋 Getting stack outputs..." -ForegroundColor Cyan
$OUTPUTS = aws cloudformation describe-stacks --stack-name $STACK_NAME --region $REGION --query 'Stacks[0].Outputs' | ConvertFrom-Json

$INSTANCE_ID = ($OUTPUTS | Where-Object { $_.OutputKey -eq "PlaywrightMCPInstanceId" }).OutputValue
$PUBLIC_IP = ($OUTPUTS | Where-Object { $_.OutputKey -eq "PlaywrightMCPPublicIP" }).OutputValue
$ENDPOINT = ($OUTPUTS | Where-Object { $_.OutputKey -eq "PlaywrightMCPEndpoint" }).OutputValue
$SETUP_BUCKET = ($OUTPUTS | Where-Object { $_.OutputKey -eq "SetupScriptBucket" }).OutputValue

Write-Host "✅ Deployment complete!" -ForegroundColor Green
Write-Host ""
Write-Host " Deployment Summary:" -ForegroundColor Yellow
Write-Host "  Instance ID: $INSTANCE_ID"
Write-Host "  Public IP: $PUBLIC_IP"
Write-Host "  Endpoint: $ENDPOINT"
Write-Host "  Setup Bucket: $SETUP_BUCKET"
Write-Host ""

# Wait for instance to be running
Write-Host "⏳ Waiting for instance to be ready..." -ForegroundColor Cyan
aws ec2 wait instance-running --instance-ids $INSTANCE_ID --region $REGION

# Upload setup script
Write-Host "📤 Uploading setup script to S3..." -ForegroundColor Cyan
aws s3 cp ec2-setup-free.sh "s3://$SETUP_BUCKET/ec2-setup-free.sh"

# Wait a bit for instance to be fully ready
Write-Host "⏳ Waiting for instance to be fully ready..." -ForegroundColor Cyan
Start-Sleep -Seconds 60

# Run setup script
Write-Host "🔄 Running setup script on EC2..." -ForegroundColor Cyan
$COMMAND_ID = aws ssm send-command --instance-ids $INSTANCE_ID --document-name "AWS-RunShellScript" --parameters "commands=[`"aws s3 cp s3://$SETUP_BUCKET/ec2-setup-free.sh /tmp/ec2-setup-free.sh && chmod +x /tmp/ec2-setup-free.sh && /tmp/ec2-setup-free.sh`"]" --region $REGION --query 'Command.CommandId' --output text

Write-Host "✅ Setup command sent: $COMMAND_ID" -ForegroundColor Green
Write-Host ""
Write-Host "🎉 Free Tier EC2 deployment initiated!" -ForegroundColor Green
Write-Host ""
Write-Host " Next Steps:" -ForegroundColor Yellow
Write-Host "1. Wait 5-10 minutes for setup to complete"
Write-Host "2. Check setup progress:"
Write-Host "   aws ssm get-command-invocation --command-id $COMMAND_ID --instance-id $INSTANCE_ID --region $REGION"
Write-Host ""
Write-Host "3. Test the endpoint:"
Write-Host "   curl $ENDPOINT/health"
Write-Host ""
Write-Host "4. SSH into instance (if needed):"
Write-Host "   ssh -i $KEY_PAIR_NAME.pem ubuntu@$PUBLIC_IP"
Write-Host ""
Write-Host "💰 Cost: FREE (AWS Free Tier)" -ForegroundColor Green
Write-Host "🛑 To stop instance: aws ec2 stop-instances --instance-ids $INSTANCE_ID" -ForegroundColor Yellow
Write-Host " To start again: aws ec2 start-instances --instance-ids $INSTANCE_ID" -ForegroundColor Yellow