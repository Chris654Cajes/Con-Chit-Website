require 'socket'
require 'json'
require 'thread'
require 'uri'
require 'securerandom'

# Simple in-memory message storage
$messages = []
$message_lock = Mutex.new
$sessions = {}

# Helper to add message
def add_message(username, content)
  $message_lock.synchronize do
    message = {
      id: $messages.length + 1,
      username: username,
      content: content,
      timestamp: Time.now.strftime("%H:%M:%S")
    }
    $messages << message
    
    # Keep only last 50 messages
    $messages = $messages.last(50) if $messages.length > 50
    
    message
  end
end

# Generate HTML content
def generate_html(content, session_id = nil)
  username = $sessions[session_id]
  
  html = <<-HTML
<!DOCTYPE html>
<html>
<head>
  <title>Con-Chit - Local Chat</title>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <style>
    * { margin: 0; padding: 0; box-sizing: border-box; }
    body {
      font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
      background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
      min-height: 100vh;
      display: flex;
      justify-content: center;
      align-items: center;
    }
    .container {
      background: white;
      border-radius: 15px;
      box-shadow: 0 20px 40px rgba(0,0,0,0.1);
      overflow: hidden;
      width: 90%;
      max-width: 800px;
      height: 80vh;
      display: flex;
      flex-direction: column;
    }
    .header {
      background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
      color: white;
      padding: 20px;
      text-align: center;
    }
    .header h1 { font-size: 2rem; margin-bottom: 5px; }
    .header p { opacity: 0.9; font-size: 0.9rem; }
    .content { flex: 1; padding: 20px; overflow-y: auto; }
    .form-group { margin-bottom: 20px; }
    .form-group label {
      display: block; margin-bottom: 5px; font-weight: 600; color: #333;
    }
    .form-group input {
      width: 100%; padding: 12px; border: 2px solid #e1e5e9;
      border-radius: 8px; font-size: 1rem; transition: border-color 0.3s;
    }
    .form-group input:focus { outline: none; border-color: #667eea; }
    .btn {
      background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
      color: white; border: none; padding: 12px 24px; border-radius: 8px;
      font-size: 1rem; cursor: pointer; transition: transform 0.2s; width: 100%;
    }
    .btn:hover { transform: translateY(-2px); }
    .btn-secondary { background: #6c757d; }
    .btn-small { padding: 8px 16px; font-size: 0.9rem; width: auto; }
    .chat-container { display: flex; flex-direction: column; height: 100%; }
    .messages {
      flex: 1; overflow-y: auto; padding: 20px; background: #f8f9fa;
      border-radius: 8px; margin-bottom: 20px;
    }
    .message {
      margin-bottom: 15px; padding: 10px 15px; border-radius: 10px;
      background: white; box-shadow: 0 2px 5px rgba(0,0,0,0.1);
    }
    .message-header {
      display: flex; justify-content: space-between; margin-bottom: 5px;
      font-size: 0.8rem; color: #666;
    }
    .message-username { font-weight: 600; color: #667eea; }
    .message-content { color: #333; line-height: 1.4; }
    .message-input { display: flex; gap: 10px; }
    .message-input input {
      flex: 1; padding: 12px; border: 2px solid #e1e5e9;
      border-radius: 8px; font-size: 1rem;
    }
    .message-input button {
      padding: 12px 20px; background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
      color: white; border: none; border-radius: 8px; cursor: pointer;
      transition: transform 0.2s;
    }
    .message-input button:hover { transform: translateY(-2px); }
    .user-info {
      display: flex; justify-content: space-between; align-items: center;
      margin-bottom: 10px; padding: 10px; background: #e8f4fd;
      border-radius: 8px; color: #0066cc;
    }
    .status-indicator {
      display: inline-block; width: 8px; height: 8px; background: #4caf50;
      border-radius: 50%; margin-right: 5px; animation: pulse 2s infinite;
    }
    @keyframes pulse {
      0% { opacity: 1; } 50% { opacity: 0.5; } 100% { opacity: 1; }
    }
    .error { color: #dc3545; margin-bottom: 15px; padding: 10px; background: #f8d7da; border: 1px solid #f5c6cb; border-radius: 5px; }
    .info-box {
      margin-top: 30px; padding: 20px; background: #f8f9fa; border-radius: 8px;
    }
    .info-box h3 { margin-bottom: 10px; color: #333; }
    .info-box ul { list-style: none; padding: 0; }
    .info-box li { margin-bottom: 8px; }
    
    /* Theme Selector */
    .theme-selector {
      display: flex;
      align-items: center;
      gap: 10px;
    }
    .theme-selector select {
      padding: 8px 12px;
      border: 2px solid #e1e5e9;
      border-radius: 8px;
      font-size: 0.9rem;
      background: white;
      cursor: pointer;
    }
    
    /* Theme Definitions */
    body.light {
      background: linear-gradient(135deg, #f5f5f5 0%, #e0e0e0 100%);
    }
    body.light .container { background: white; }
    body.light .header { 
      background: linear-gradient(135deg, #6c757d 0%, #495057 100%);
      color: white;
    }
    body.light .btn, body.light .message-input button {
      background: linear-gradient(135deg, #6c757d 0%, #495057 100%);
      color: white;
    }
    body.light .message-username { color: #6c757d; }
    body.light .form-group input:focus { border-color: #6c757d; }
    
    body.dark {
      background: linear-gradient(135deg, #1a1a1a 0%, #2d2d2d 100%);
    }
    body.dark .container { background: #2d2d2d; color: #ffffff; }
    body.dark .header { 
      background: linear-gradient(135deg, #424242 0%, #212121 100%);
      color: white;
    }
    body.dark .btn, body.dark .message-input button {
      background: linear-gradient(135deg, #424242 0%, #212121 100%);
      color: white;
    }
    body.dark .message {
      background: #3d3d3d;
      color: #ffffff;
    }
    body.dark .message-content { color: #ffffff; }
    body.dark .messages { background: #1a1a1a; }
    body.dark .form-group input {
      background: #3d3d3d;
      border-color: #555;
      color: white;
    }
    body.dark .message-input input {
      background: #3d3d3d;
      border-color: #555;
      color: white;
    }
    body.dark .message-username { color: #9e9e9e; }
    body.dark .form-group input:focus { border-color: #9e9e9e; }
    body.dark .info-box { background: #1a1a1a; }
    body.dark .info-box h3 { color: #ffffff; }
    body.dark .user-info { background: #1a1a1a; color: #9e9e9e; }
    
    body.blue {
      background: linear-gradient(135deg, #2196F3 0%, #1976D2 100%);
    }
    body.blue .btn, body.blue .message-input button {
      background: linear-gradient(135deg, #2196F3 0%, #1976D2 100%);
      color: white;
    }
    body.blue .message-username { color: #2196F3; }
    body.blue .form-group input:focus { border-color: #2196F3; }
    
    body.yellow {
      background: linear-gradient(135deg, #FFC107 0%, #FF9800 100%);
    }
    body.yellow .btn, body.yellow .message-input button {
      background: linear-gradient(135deg, #FFC107 0%, #FF9800 100%);
      color: #333;
    }
    body.yellow .message-username { color: #FF9800; }
    body.yellow .form-group input:focus { border-color: #FF9800; }
    
    body.red {
      background: linear-gradient(135deg, #f44336 0%, #d32f2f 100%);
    }
    body.red .btn, body.red .message-input button {
      background: linear-gradient(135deg, #f44336 0%, #d32f2f 100%);
      color: white;
    }
    body.red .message-username { color: #f44336; }
    body.red .form-group input:focus { border-color: #f44336; }
    
    body.purple {
      background: linear-gradient(135deg, #9C27B0 0%, #7B1FA2 100%);
    }
    body.purple .btn, body.purple .message-input button {
      background: linear-gradient(135deg, #9C27B0 0%, #7B1FA2 100%);
      color: white;
    }
    body.purple .message-username { color: #9C27B0; }
    body.purple .form-group input:focus { border-color: #9C27B0; }
    
    body.orange {
      background: linear-gradient(135deg, #FF5722 0%, #E64A19 100%);
    }
    body.orange .btn, body.orange .message-input button {
      background: linear-gradient(135deg, #FF5722 0%, #E64A19 100%);
      color: white;
    }
    body.orange .message-username { color: #FF5722; }
    body.orange .form-group input:focus { border-color: #FF5722; }
    
    body.green {
      background: linear-gradient(135deg, #4CAF50 0%, #388E3C 100%);
    }
    body.green .btn, body.green .message-input button {
      background: linear-gradient(135deg, #4CAF50 0%, #388E3C 100%);
      color: white;
    }
    body.green .message-username { color: #4CAF50; }
    body.green .form-group input:focus { border-color: #4CAF50; }
    
    body.brown {
      background: linear-gradient(135deg, #795548 0%, #5D4037 100%);
    }
    body.brown .btn, body.brown .message-input button {
      background: linear-gradient(135deg, #795548 0%, #5D4037 100%);
      color: white;
    }
    body.brown .message-username { color: #795548; }
    body.brown .form-group input:focus { border-color: #795548; }
    
    body.magenta {
      background: linear-gradient(135deg, #E91E63 0%, #C2185B 100%);
    }
    body.magenta .btn, body.magenta .message-input button {
      background: linear-gradient(135deg, #E91E63 0%, #C2185B 100%);
      color: white;
    }
    body.magenta .message-username { color: #E91E63; }
    body.magenta .form-group input:focus { border-color: #E91E63; }
  </style>
</head>
<body>
  <div class="container">
    <div class="header">
      <h1>Con-Chit</h1>
      <p>Local Wi-Fi Chat Room</p>
    </div>
    <div class="content">
      #{content}
    </div>
  </div>
</body>
</html>
  HTML
  html
end

# Generate login page
def login_page(error = nil)
  content = <<-CONTENT
    #{error ? "<div class='error'>#{error}</div>" : ""}
    <form action="/login" method="post">
      <div class="form-group">
        <label for="username">Enter your name to start chatting:</label>
        <input type="text" id="username" name="username" placeholder="Your name..." required maxlength="20" autofocus>
      </div>
      <button type="submit" class="btn">Start Chatting</button>
    </form>
    <div class="info-box">
      <h3>How it works:</h3>
      <ul>
        <li>1. Enter your name above</li>
        <li>2. Start chatting with others on the same Wi-Fi</li>
        <li>3. Messages update in real-time</li>
        <li>4. No registration required</li>
      </ul>
      <p style="margin-top: 15px; font-size: 0.9rem; color: #666;">
        Access this chat room from any device on: <strong>#{Socket.gethostname}:7777</strong>
      </p>
    </div>
  CONTENT
  
  generate_html(content)
end

# Generate chat page
def chat_page(session_id)
  username = $sessions[session_id]
  messages_html = $messages.map do |msg|
    <<-MSG
      <div class="message">
        <div class="message-header">
          <span class="message-username">#{msg[:username]}</span>
          <span class="message-time">#{msg[:timestamp]}</span>
        </div>
        <div class="message-content">#{msg[:content]}</div>
      </div>
    MSG
  end.join
  
  content = <<-CONTENT
    <div class="chat-container">
      <div class="user-info">
        <div>
          <span class="status-indicator"></span>
          Chatting as: <strong>#{username}</strong>
        </div>
        <div class="theme-selector">
          <label for="theme-select">Theme:</label>
          <select id="theme-select" onchange="changeTheme()">
            <option value="default">Default</option>
            <option value="light">Light</option>
            <option value="dark">Dark</option>
            <option value="blue">Blue</option>
            <option value="yellow">Yellow</option>
            <option value="red">Red</option>
            <option value="purple">Purple</option>
            <option value="orange">Orange</option>
            <option value="green">Green</option>
            <option value="brown">Brown</option>
            <option value="magenta">Magenta</option>
          </select>
        </div>
        <div>
          <a href="/logout" class="btn btn-secondary btn-small">Logout</a>
        </div>
      </div>
      
      <div class="messages" id="messages">
        #{messages_html}
      </div>
      
      <div class="message-input">
        <input type="text" id="message-input" placeholder="Type your message..." maxlength="200">
        <button onclick="sendMessage()">Send</button>
      </div>
    </div>
    
    <script>
      let lastMessageId = #{$messages.empty? ? 0 : $messages.last[:id]};
      const sessionId = '#{session_id}';
      
      function scrollToBottom() {
        const messages = document.getElementById('messages');
        messages.scrollTop = messages.scrollHeight;
      }
      
      function sendMessage() {
        const input = document.getElementById('message-input');
        const content = input.value.trim();
        
        if (content === '') return;
        
        fetch('/api/messages', {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({ content: content, session_id: sessionId })
        })
        .then(response => response.json())
        .then(data => {
          if (data.success) {
            input.value = '';
          } else {
            console.error('Failed to send message:', data.error);
          }
        });
      }
      
      function pollMessages() {
        fetch('/api/messages?last_id=' + lastMessageId)
          .then(response => response.json())
          .then(messages => {
            if (messages.length > 0) {
              const messagesContainer = document.getElementById('messages');
              
              messages.forEach(msg => {
                const messageDiv = document.createElement('div');
                messageDiv.className = 'message';
                messageDiv.innerHTML = `
                  <div class="message-header">
                    <span class="message-username">${msg.username}</span>
                    <span class="message-time">${msg.timestamp}</span>
                  </div>
                  <div class="message-content">${msg.content}</div>
                `;
                messagesContainer.appendChild(messageDiv);
                
                if (msg.id > lastMessageId) {
                  lastMessageId = msg.id;
                }
              });
              
              scrollToBottom();
            }
          });
      }
      
      document.getElementById('message-input').addEventListener('keypress', function(e) {
        if (e.key === 'Enter') {
          sendMessage();
        }
      });
      
      scrollToBottom();
      setInterval(pollMessages, 1000);
      
      // Theme functionality
      function changeTheme() {
        const themeSelect = document.getElementById('theme-select');
        const selectedTheme = themeSelect.value;
        const body = document.body;
        
        // Remove all theme classes
        body.className = body.className.replace(/\b(light|dark|blue|yellow|red|purple|orange|green|brown|magenta)\b/g, '').trim();
        
        // Add selected theme class if not default
        if (selectedTheme !== 'default') {
          body.classList.add(selectedTheme);
        }
        
        // Save preference to localStorage
        localStorage.setItem('chatTheme', selectedTheme);
      }
      
      // Load saved theme on page load
      function loadTheme() {
        const savedTheme = localStorage.getItem('chatTheme');
        if (savedTheme) {
          const themeSelect = document.getElementById('theme-select');
          themeSelect.value = savedTheme;
          changeTheme();
        }
      }
      
      // Load theme when page loads
      loadTheme();
    </script>
  CONTENT
  
  generate_html(content, session_id)
end

# Simple HTTP server
server = TCPServer.new('0.0.0.0', 5555)
puts "Starting Con-Chit on http://localhost:5555"
puts "Access from other devices: http://192.168.1.2:5555"
puts "Debug: Server started successfully"

loop do
  client = server.accept
  Thread.new do
    request_line = client.gets
    puts "Debug: Raw request: #{request_line}"
    next unless request_line
    
    method, path, _ = request_line.split(' ')
    puts "Debug: Parsed - Method: #{method}, Path: #{path}"
    
    # Read headers
    headers = {}
    while line = client.gets
      break if line.strip.empty?
      key, value = line.split(': ', 2)
      headers[key] = value.strip
    end
    
    # Read body for POST requests
    body = ''
    if method == 'POST' && headers['Content-Length']
      body = client.read(headers['Content-Length'].to_i)
    end
    
    # Generate session ID if not present
    session_id = headers['Cookie']&.match(/session_id=([^;]+)/)&.[](1) || SecureRandom.hex(16)
    
    # Route handling
    response = case path
    when '/'
      if $sessions[session_id]
        ['302 Found', { 'Location' => '/chat' }, '']
      else
        ['200 OK', { 'Content-Type' => 'text/html' }, login_page]
      end
      
    when '/login'
      if method == 'POST'
        data = URI.decode_www_form(body).to_h
        username = data['username']&.strip
        
        if username && !username.empty? && username.length <= 20
          $sessions[session_id] = username
          ['302 Found', { 'Location' => '/chat', 'Set-Cookie' => "session_id=#{session_id}" }, '']
        else
          ['200 OK', { 'Content-Type' => 'text/html' }, login_page("Please enter a valid name (max 20 characters)")]
        end
      else
        ['404 Not Found', { 'Content-Type' => 'text/html' }, 'Not Found']
      end
      
    when '/chat'
      if $sessions[session_id]
        ['200 OK', { 'Content-Type' => 'text/html', 'Set-Cookie' => "session_id=#{session_id}" }, chat_page(session_id)]
      else
        ['302 Found', { 'Location' => '/' }, '']
      end
      
    when '/logout'
      $sessions.delete(session_id)
      ['302 Found', { 'Location' => '/', 'Set-Cookie' => "session_id=; expires=Thu, 01 Jan 1970 00:00:00 GMT" }, '']
      
    when '/api/messages'
      puts "Debug: API messages endpoint - #{method} #{path}"
      if method == 'POST'
        puts "Debug: POST body: #{body}"
        data = JSON.parse(body)
        username = $sessions[session_id]
        content = data['content']
        
        puts "Debug: Username: #{username}, Content: #{content}"
        
        if username && content && !content.strip.empty?
          message = add_message(username, content.strip)
          puts "Debug: Message added successfully: #{message}"
          ['200 OK', { 'Content-Type' => 'application/json' }, { success: true, message: message }.to_json]
        else
          puts "Debug: Failed to add message - missing username or content"
          ['400 Bad Request', { 'Content-Type' => 'application/json' }, { success: false, error: 'Message content required' }.to_json]
        end
      else
        last_id = path.match(/last_id=(\d+)/)&.[](1)&.to_i || 0
        new_messages = $messages.select { |msg| msg[:id] > last_id }
        puts "Debug: Returning #{new_messages.length} new messages since ID #{last_id}"
        ['200 OK', { 'Content-Type' => 'application/json' }, new_messages.to_json]
      end
      
    else
      ['404 Not Found', { 'Content-Type' => 'text/html' }, 'Not Found']
    end
    
    # Send response
    client.puts "HTTP/1.1 #{response[0]}"
    response[1].each { |k, v| client.puts "#{k}: #{v}" }
    client.puts "Content-Length: #{response[2].bytesize}"
    client.puts "Connection: close"
    client.print response[2]
    client.close
    
    puts "Debug: Response sent - Status: #{response[0]}, Body length: #{response[2].bytesize}"
  end
end
