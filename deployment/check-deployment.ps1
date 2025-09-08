# PowerShell version of status checker

$STACK_NAME = "playwright-mcp-free"
$REGION = "us-east-1"

Write-Host "🔍 Checking deployment status..." -ForegroundColor Cyan

try {
    # Get stack outputs
    $OUTPUTS = aws cloudformation describe-stacks --stack-name $STACK_NAME --region $REGION --query 'Stacks[0].Outputs' | ConvertFrom-Json
    
    $INSTANCE_ID = ($OUTPUTS | Where-Object { $_.OutputKey -eq "PlaywrightMCPInstanceId" }).OutputValue
    $PUBLIC_IP = ($OUTPUTS | Where-Object { $_.OutputKey -eq "PlaywrightMCPPublicIP" }).OutputValue
    $ENDPOINT = ($OUTPUTS | Where-Object { $_.OutputKey -eq "PlaywrightMCPEndpoint" }).OutputValue
    
    Write-Host "✅ Stack deployed successfully!" -ForegroundColor Green
    Write-Host "  Instance ID: $INSTANCE_ID"
    Write-Host "  Public IP: $PUBLIC_IP"
    Write-Host "  Endpoint: $ENDPOINT"
    Write-Host ""
    
    # Check instance status
    $INSTANCE_STATE = aws ec2 describe-instances --instance-ids $INSTANCE_ID --region $REGION --query 'Reservations[0].Instances[0].State.Name' --output text
    
    Write-Host "️  Instance Status: $INSTANCE_STATE" -ForegroundColor Yellow
    
    if ($INSTANCE_STATE -eq "running") {
        Write-Host "🧪 Testing endpoint..." -ForegroundColor Cyan
        try {
            $response = Invoke-WebRequest -Uri "$ENDPOINT/health" -TimeoutSec 10
            Write-Host "✅ Playwright MCP Server is responding!" -ForegroundColor Green
        } catch {
            Write-Host "⏳ Server may still be starting up..." -ForegroundColor Yellow
        }
    }
} catch {
    Write-Host "❌ Stack not found or not deployed yet" -ForegroundColor Red
}