// Direct LLM Integration - No API Navigation
class DirectLLMClient {
    constructor() {
        this.apiUrl = 'https://ruz928sxih.execute-api.us-east-1.amazonaws.com/Prod/mcp/browser-action';
        this.isLoading = false;
    }

    async sendMessage(message) {
        if (this.isLoading) return;
        
        this.isLoading = true;
        this.showLoading();

        try {
            const response = await fetch(this.apiUrl, {
                method: 'POST',
                headers: {
                    'Content-Type': 'application/json',
                },
                body: JSON.stringify({ message: message })
            });

            if (!response.ok) {
                throw new Error(`HTTP error! status: ${response.status}`);
            }

            const data = await response.json();
            this.displayResponse(data);
            
        } catch (error) {
            console.error('Error:', error);
            this.displayError(error.message);
        } finally {
            this.isLoading = false;
            this.hideLoading();
        }
    }

    displayResponse(data) {
        const chatContainer = document.getElementById('chat-container');
        const messageDiv = document.createElement('div');
        messageDiv.className = 'message ai-message';
        
        let content = `
            <div class="message-content">
                <strong>AI Response:</strong><br>
                ${data.message || 'No message received'}
            </div>
        `;
        
        if (data.tools_used && data.tools_used.length > 0) {
            content += `
                <div class="tools-used">
                    <strong>Tools Used:</strong> ${data.tools_used.join(', ')}
                </div>
            `;
        }
        
        if (data.results && data.results.length > 0) {
            content += '<div class="results">';
            data.results.forEach(result => {
                content += `
                    <div class="result-item">
                        <strong>${result.tool || 'Action'}:</strong> 
                        ${result.success ? '✅' : '❌'} 
                        ${result.result || 'No result'}
                    </div>
                `;
            });
            content += '</div>';
        }
        
        messageDiv.innerHTML = content;
        chatContainer.appendChild(messageDiv);
        chatContainer.scrollTop = chatContainer.scrollHeight;
    }

    displayError(errorMessage) {
        const chatContainer = document.getElementById('chat-container');
        const messageDiv = document.createElement('div');
        messageDiv.className = 'message error-message';
        messageDiv.innerHTML = `
            <div class="message-content">
                <strong>Error:</strong> ${errorMessage}
            </div>
        `;
        chatContainer.appendChild(messageDiv);
        chatContainer.scrollTop = chatContainer.scrollHeight;
    }

    showLoading() {
        const chatContainer = document.getElementById('chat-container');
        const loadingDiv = document.createElement('div');
        loadingDiv.id = 'loading-message';
        loadingDiv.className = 'message loading-message';
        loadingDiv.innerHTML = `
            <div class="message-content">
                <div class="loading-spinner"></div>
                <span>AI is thinking...</span>
            </div>
        `;
        chatContainer.appendChild(loadingDiv);
        chatContainer.scrollTop = chatContainer.scrollHeight;
    }

    hideLoading() {
        const loadingDiv = document.getElementById('loading-message');
        if (loadingDiv) {
            loadingDiv.remove();
        }
    }
}

// Initialize the direct LLM client
const llmClient = new DirectLLMClient();

// Handle form submission
document.getElementById('message-form').addEventListener('submit', function(e) {
    e.preventDefault();
    const messageInput = document.getElementById('message-input');
    const message = messageInput.value.trim();
    
    if (message) {
        // Add user message to chat
        const chatContainer = document.getElementById('chat-container');
        const userMessageDiv = document.createElement('div');
        userMessageDiv.className = 'message user-message';
        userMessageDiv.innerHTML = `
            <div class="message-content">
                <strong>You:</strong> ${message}
            </div>
        `;
        chatContainer.appendChild(userMessageDiv);
        chatContainer.scrollTop = chatContainer.scrollHeight;
        
        // Send to LLM
        llmClient.sendMessage(message);
        
        // Clear input
        messageInput.value = '';
    }
});

// Add some CSS for better styling
const style = document.createElement('style');
style.textContent = `
    .loading-spinner {
        display: inline-block;
        width: 20px;
        height: 20px;
        border: 3px solid #f3f3f3;
        border-top: 3px solid #3498db;
        border-radius: 50%;
        animation: spin 1s linear infinite;
        margin-right: 10px;
    }
    
    @keyframes spin {
        0% { transform: rotate(0deg); }
        100% { transform: rotate(360deg); }
    }
    
    .tools-used {
        margin: 10px 0;
        padding: 10px;
        background-color: #f8f9fa;
        border-radius: 5px;
        border-left: 4px solid #007bff;
    }
    
    .results {
        margin: 10px 0;
    }
    
    .result-item {
        margin: 5px 0;
        padding: 5px;
        background-color: #e9ecef;
        border-radius: 3px;
    }
    
    .error-message {
        background-color: #f8d7da;
        border-left: 4px solid #dc3545;
    }
`;
document.head.appendChild(style);

console.log('Direct LLM integration ready');
