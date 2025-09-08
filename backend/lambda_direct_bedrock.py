import json
import boto3
import base64
import os
from datetime import datetime
import uuid

def lambda_handler(event, context):
    try:
        # Parse the request
        if 'body' in event:
            body = json.loads(event['body']) if isinstance(event['body'], str) else event['body']
        else:
            body = event
        
        # Get the message from the request
        message = body.get('message', '')
        
        if not message:
            return {
                'statusCode': 400,
                'body': json.dumps({'error': 'No message provided'})
            }
        
        # Call Bedrock LLM directly
        response = call_bedrock_llm(message)
        
        return {
            'statusCode': 200,
            'headers': {
                'Content-Type': 'application/json',
                'Access-Control-Allow-Origin': '*',
                'Access-Control-Allow-Methods': 'POST, OPTIONS',
                'Access-Control-Allow-Headers': 'Content-Type'
            },
            'body': json.dumps(response)
        }
        
    except Exception as e:
        return {
            'statusCode': 500,
            'body': json.dumps({'error': str(e)})
        }

def call_bedrock_llm(message):
    """Call Bedrock LLM directly to process the message"""
    try:
        # Initialize Bedrock client
        bedrock = boto3.client('bedrock-runtime', region_name='us-east-1')
        
        # Create the prompt for the LLM
        prompt = f"""You are an AI assistant that can control web browsers. 
        
User request: {message}

Based on the user's request, determine what actions to take and respond with a JSON object containing:
1. A natural language response explaining what you're doing
2. The tools you need to use
3. The results of your actions

Available tools:
- navigate: Go to a website
- screenshot: Take a screenshot
- click: Click on an element
- type: Type text into an element
- scroll: Scroll the page

Respond with a JSON object in this format:
{{
    "message": "I've successfully completed your request: '{message}'",
    "tools_used": ["navigate", "screenshot"],
    "results": [
        {{
            "tool": "navigate",
            "success": true,
            "result": "Successfully navigated to the website"
        }},
        {{
            "tool": "screenshot",
            "success": true,
            "result": "Screenshot captured successfully"
        }}
    ]
}}"""

        # Call Bedrock
        response = bedrock.invoke_model(
            modelId='anthropic.claude-3-sonnet-20240229-v1:0',
            body=json.dumps({
                "anthropic_version": "bedrock-2023-05-31",
                "max_tokens": 1000,
                "messages": [
                    {
                        "role": "user",
                        "content": prompt
                    }
                ]
            })
        )
        
        # Parse the response
        response_body = json.loads(response['body'].read())
        content = response_body['content'][0]['text']
        
        # Try to parse as JSON, if not return as text
        try:
            return json.loads(content)
        except:
            return {
                "message": content,
                "tools_used": [],
                "results": []
            }
            
    except Exception as e:
        return {
            "message": f"Error processing request: {str(e)}",
            "tools_used": [],
            "results": []
        }
