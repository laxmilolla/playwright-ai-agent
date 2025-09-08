const express = require('express');
const { chromium } = require('playwright');

const app = express();
app.use(express.json());

// Add CORS middleware
app.use((req, res, next) => {
    res.header('Access-Control-Allow-Origin', '*');
    res.header('Access-Control-Allow-Headers', 'Content-Type,X-Amz-Date,Authorization,X-Api-Key,X-Amz-Security-Token');
    res.header('Access-Control-Allow-Methods', 'GET,POST,PUT,DELETE,OPTIONS');
    res.header('Access-Control-Max-Age', '86400');
    
    if (req.method === 'OPTIONS') {
        res.status(200).end();
        return;
    }
    next();
});

const PORT = 4001;
let browser = null;
let page = null;

async function initBrowser() {
    if (!browser) {
        browser = await chromium.launch({ 
            headless: true,
            args: ['--no-sandbox', '--disable-setuid-sandbox']
        });
        page = await browser.newPage();
    }
}

app.post('/api/navigate', async (req, res) => {
    try {
        await initBrowser();
        const { url } = req.body;
        await page.goto(url);
        res.json({ success: true, url, message: 'Navigation successful' });
    } catch (error) {
        res.status(500).json({ success: false, error: error.message });
    }
});

app.post('/api/screenshot', async (req, res) => {
    try {
        await initBrowser();
        const screenshot = await page.screenshot({ type: 'png' });
        res.set('Content-Type', 'image/png');
        res.send(screenshot);
    } catch (error) {
        res.status(500).json({ success: false, error: error.message });
    }
});

app.post('/api/click', async (req, res) => {
    try {
        await initBrowser();
        const { selector } = req.body;
        await page.click(selector);
        res.json({ success: true, selector, message: 'Click successful' });
    } catch (error) {
        res.status(500).json({ success: false, error: error.message });
    }
});

app.post('/api/type', async (req, res) => {
    try {
        await initBrowser();
        const { text, selector } = req.body;
        if (selector) {
            await page.fill(selector, text);
        } else {
            await page.keyboard.type(text);
        }
        res.json({ success: true, text, message: 'Type successful' });
    } catch (error) {
        res.status(500).json({ success: false, error: error.message });
    }
});

app.get('/api/content', async (req, res) => {
    try {
        await initBrowser();
        const content = await page.content();
        res.json({ success: true, content });
    } catch (error) {
        res.status(500).json({ success: false, error: error.message });
    }
});

app.get('/api/health', (req, res) => {
    res.json({ status: 'OK', timestamp: new Date().toISOString() });
});

app.listen(PORT, '0.0.0.0', () => {
    console.log(`Simple Playwright API running on port ${PORT}`);
});
