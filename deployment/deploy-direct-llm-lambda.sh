#!/bin/bash

echo "íº€ Deploying Direct LLM Lambda Function..."

# Create deployment package
cd ../backend
zip -r ../deployment/lambda-direct-llm.zip lambda_direct_bedrock.py

# Deploy to Lambda
aws lambda update-function-code \
  --function-name mcp-server-MCPServerFunction-c3WN1edOdfif \
  --zip-file fileb://../deployment/lambda-direct-llm.zip \
  --region us-east-1

echo "âœ… Direct LLM Lambda function deployed successfully!"
echo "í´— API Endpoint: https://ruz928sxih.execute-api.us-east-1.amazonaws.com/Prod/mcp/browser-action"
