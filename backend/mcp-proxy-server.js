const express = require('express');
const axios = require('axios');
const EventSource = require('eventsource');

const app = express();
app.use(express.json());

const MCP_SERVER_URL = 'http://localhost:3000/mcp';
const PORT = 4000;

let mcpSessionId = null;
let mcpInitialized = false;

// Initialize MCP connection
async function initializeMCP() {
    try {
        console.log('Initializing MCP connection...');
        
        // Step 1: Initialize
        const initResponse = await axios.post(MCP_SERVER_URL, {
            jsonrpc: '2.0',
            method: 'initialize',
            params: {
                protocolVersion: '2024-11-05',
                capabilities: { tools: {} },
                clientInfo: { name: 'mcp-proxy', version: '1.0.0' }
            },
            id: 1
        }, {
            headers: {
                'Content-Type': 'application/json',
                'Accept': 'application/json, text/event-stream'
            }
        });

        console.log('MCP Initialize response:', initResponse.data);

        // Step 2: Send initialized notification (optional)
        try {
            await axios.post(MCP_SERVER_URL, {
                jsonrpc: '2.0',
                method: 'notifications/initialized',
                params: {}
            }, {
                headers: {
                    'Content-Type': 'application/json',
                    'Accept': 'application/json, text/event-stream'
                }
            });
            console.log('MCP initialized notification sent');
        } catch (notifError) {
            console.log('Initialized notification failed (this might be OK):', notifError.message);
        }

        console.log('MCP initialized successfully');
        mcpInitialized = true;

    } catch (error) {
        console.error('Error initializing MCP:', error.message);
        mcpInitialized = false;
    }
}

// REST endpoint to navigate to a URL
app.post('/api/navigate', async (req, res) => {
    if (!mcpInitialized) {
        return res.status(500).json({ error: 'MCP not initialized' });
    }

    try {
        const { url } = req.body;
        console.log(`Navigating to: ${url}`);

        const response = await axios.post(MCP_SERVER_URL, {
            jsonrpc: '2.0',
            method: 'tools/call',
            params: {
                name: 'browser_navigate',
                arguments: { url }
            },
            id: Date.now()
        }, {
            headers: {
                'Content-Type': 'application/json',
                'Accept': 'application/json, text/event-stream'
            }
        });

        res.json({ success: true, result: response.data });
    } catch (error) {
        console.error('Navigation error:', error.message);
        res.status(500).json({ error: error.message });
    }
});

// REST endpoint to take screenshot
app.post('/api/screenshot', async (req, res) => {
    if (!mcpInitialized) {
        return res.status(500).json({ error: 'MCP not initialized' });
    }

    try {
        const response = await axios.post(MCP_SERVER_URL, {
            jsonrpc: '2.0',
            method: 'tools/call',
            params: {
                name: 'browser_take_screenshot',
                arguments: {}
            },
            id: Date.now()
        }, {
            headers: {
                'Content-Type': 'application/json',
                'Accept': 'application/json, text/event-stream'
            }
        });

        res.json({ success: true, result: response.data });
    } catch (error) {
        console.error('Screenshot error:', error.message);
        res.status(500).json({ error: error.message });
    }
});

// Health check
app.get('/api/health', (req, res) => {
    res.json({ 
        status: 'OK', 
        mcp_initialized: mcpInitialized,
        timestamp: new Date().toISOString() 
    });
});

// Start the proxy server
app.listen(PORT, '0.0.0.0', async () => {
    console.log(`MCP Proxy server running on port ${PORT}`);
    await initializeMCP();
});
