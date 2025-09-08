import json
import urllib.request
import urllib.parse
import os

def lambda_handler(event, context):
    # Get EC2 URL from environment variable (now pointing to port 4001)
    ec2_url = os.environ.get('EC2_PLAYWRIGHT_URL', 'http://98.80.194.65:4001')
    
    try:
        # Parse the request
        if 'body' in event:
            body = json.loads(event['body']) if isinstance(event['body'], str) else event['body']
        else:
            body = event
            
        # Get the path
        path = event.get('path', '')
        
        # Handle different endpoints
        if path == '/browser-action':
            return handle_browser_action(body, ec2_url)
        elif path == '/test-ec2':
            return test_ec2_connection(ec2_url)
        elif path == '/test-mcp':
            return test_mcp_connection(ec2_url)
        elif path == '/status':
            return get_status(ec2_url)
        else:
            return {
                'statusCode': 200,
                'headers': {'Content-Type': 'application/json'},
                'body': json.dumps({
                    'message': 'Simple Playwright API (EC2 Integration) is running',
                    'endpoints': [
                        '/test-mcp - Test MCP connection',
                        '/test-ec2 - Test EC2 Playwright server connection', 
                        '/browser-action - Execute browser action',
                        '/status - Check MCP status'
                    ],
                    'ec2_url': ec2_url,
                    'available_actions': ['navigate', 'screenshot', 'click', 'type']
                })
            }
            
    except Exception as e:
        return {
            'statusCode': 500,
            'headers': {'Content-Type': 'application/json'},
            'body': json.dumps({'error': str(e)})
        }

def make_api_request(url, endpoint, data=None):
    """Make a request to the simple Playwright API"""
    full_url = f"{url}{endpoint}"
    
    if data:
        data_json = json.dumps(data).encode('utf-8')
        req = urllib.request.Request(full_url, data=data_json, headers={'Content-Type': 'application/json'})
    else:
        req = urllib.request.Request(full_url)
    
    try:
        with urllib.request.urlopen(req, timeout=30) as response:
            return response.read().decode('utf-8')
    except Exception as e:
        return f"Error: {str(e)}"

def handle_browser_action(body, ec2_url):
    """Handle browser action requests"""
    try:
        action = body.get('action', 'navigate')
        url = body.get('url', 'https://google.com')
        selector = body.get('selector', '')
        text = body.get('text', '')
        
        if action == 'navigate':
            result = make_api_request(ec2_url, '/api/navigate', {'url': url})
        elif action == 'screenshot':
            result = make_api_request(ec2_url, '/api/screenshot')
        elif action == 'click':
            result = make_api_request(ec2_url, '/api/click', {'selector': selector})
        elif action == 'type':
            result = make_api_request(ec2_url, '/api/type', {'text': text, 'selector': selector})
        elif action == 'content':
            result = make_api_request(ec2_url, '/api/content')
        else:
            result = json.dumps({'error': f'Unknown action: {action}. Available actions: navigate, screenshot, click, type, content'})
        
        return {
            'statusCode': 200,
            'headers': {'Content-Type': 'application/json'},
            'body': json.dumps({
                'action': action,
                'url': url,
                'selector': selector,
                'text': text,
                'result': result,
                'status': 'success'
            })
        }
        
    except Exception as e:
        return {
            'statusCode': 500,
            'headers': {'Content-Type': 'application/json'},
            'body': json.dumps({'error': f'Browser action failed: {str(e)}'})
        }

def test_ec2_connection(ec2_url):
    """Test connection to EC2 simple Playwright API"""
    try:
        health_response = make_api_request(ec2_url, '/api/health')
        
        return {
            'statusCode': 200,
            'headers': {'Content-Type': 'application/json'},
            'body': json.dumps({
                'message': 'EC2 Simple Playwright API test results',
                'ec2_url': ec2_url,
                'health_response': health_response,
                'status': 'success'
            })
        }
    except Exception as e:
        return {
            'statusCode': 500,
            'headers': {'Content-Type': 'application/json'},
            'body': json.dumps({
                'message': 'EC2 Simple Playwright API connection failed',
                'ec2_url': ec2_url,
                'error': str(e),
                'status': 'error'
            })
        }

def test_mcp_connection(ec2_url):
    """Test MCP connection (legacy endpoint)"""
    return {
        'statusCode': 200,
        'headers': {'Content-Type': 'application/json'},
        'body': json.dumps({
            'message': 'MCP connection test (using Simple Playwright API)',
            'ec2_url': ec2_url,
            'status': 'success'
        })
    }

def get_status(ec2_url):
    """Get API status"""
    return {
        'statusCode': 200,
        'headers': {'Content-Type': 'application/json'},
        'body': json.dumps({
            'message': 'Simple Playwright API (EC2 Integration) is running',
            'endpoints': [
                '/test-mcp - Test MCP connection',
                '/test-ec2 - Test EC2 Playwright server connection',
                '/browser-action - Execute browser action',
                '/status - Check API status'
            ],
            'ec2_url': ec2_url,
            'available_actions': ['navigate', 'screenshot', 'click', 'type', 'content']
        })
    }