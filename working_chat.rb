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
      display: flex;
      justify-content: space-between;
      align-items: center;
      margin-bottom: 10px;
      padding: 15px;
      background: #e8f4fd;
      border-radius: 8px;
      color: #0066cc;
      min-height: 60px;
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
    body.light .container { 
      background: white;
      color: #333;
    }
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
    body.light .message {
      background: #f8f9fa;
      border: 1px solid #e9ecef;
    }
    body.light .message-header { color: #6c757d; }
    body.light .message-content { color: #333; }
    body.light .messages { background: #f8f9fa; }
    body.light .user-info { background: #e9ecef; color: #495057; }
    body.light .form-group label { color: #495057; }
    body.light .form-group input {
      background: white;
      border-color: #e9ecef;
      color: #333;
    }
    body.light .message-input input {
      background: white;
      border-color: #e9ecef;
      color: #333;
    }
    body.light .btn-secondary { background: #6c757d; color: white; }
    body.light .theme-selector select {
      background: white;
      border-color: #e9ecef;
      color: #333;
    }
    body.light .info-box { background: #f8f9fa; }
    body.light .info-box h3 { color: #495057; }
    
    body.dark {
      background: linear-gradient(135deg, #1a1a1a 0%, #2d2d2d 100%);
    }
    body.dark .container { 
      background: #2d2d2d;
      color: #ffffff;
    }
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
      border: 1px solid #555;
    }
    body.dark .message-content { color: #ffffff; }
    body.dark .message-header { color: #bbb; }
    body.dark .messages { 
      background: #1a1a1a;
      border: 1px solid #333;
    }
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
    body.dark .form-group label { color: #ffffff; }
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
    body.dark .btn-secondary { background: #555; color: white; }
    body.dark .theme-selector select {
      background: #3d3d3d;
      border-color: #555;
      color: white;
    }
    
    body.blue {
      background: linear-gradient(135deg, #2196F3 0%, #1976D2 100%);
    }
    body.blue .container { 
      background: white;
      color: #333;
    }
    body.blue .header { 
      background: linear-gradient(135deg, #2196F3 0%, #1976D2 100%);
      color: white;
    }
    body.blue .btn, body.blue .message-input button {
      background: linear-gradient(135deg, #2196F3 0%, #1976D2 100%);
      color: white;
    }
    body.blue .message-username { color: #2196F3; }
    body.blue .form-group input:focus { border-color: #2196F3; }
    body.blue .message {
      background: #e3f2fd;
      border: 1px solid #bbdefb;
    }
    body.blue .message-header { color: #1565c0; }
    body.blue .message-content { color: #333; }
    body.blue .messages { background: #e3f2fd; }
    body.blue .user-info { background: #bbdefb; color: #1565c0; }
    body.blue .form-group label { color: #1565c0; }
    body.blue .form-group input {
      background: white;
      border-color: #bbdefb;
      color: #333;
    }
    body.blue .message-input input {
      background: white;
      border-color: #bbdefb;
      color: #333;
    }
    body.blue .btn-secondary { background: #1976D2; color: white; }
    body.blue .theme-selector select {
      background: white;
      border-color: #bbdefb;
      color: #333;
    }
    body.blue .info-box { background: #e3f2fd; }
    body.blue .info-box h3 { color: #1565c0; }
    
    body.yellow {
      background: linear-gradient(135deg, #FFC107 0%, #FF9800 100%);
    }
    body.yellow .container { 
      background: #fff8e1;
      color: #333;
    }
    body.yellow .header { 
      background: linear-gradient(135deg, #FFC107 0%, #FF9800 100%);
      color: #333;
    }
    body.yellow .btn, body.yellow .message-input button {
      background: linear-gradient(135deg, #FFC107 0%, #FF9800 100%);
      color: #333;
    }
    body.yellow .message-username { color: #ff6f00; }
    body.yellow .form-group input:focus { border-color: #ff6f00; }
    body.yellow .message {
      background: #fff3cd;
      border: 1px solid #ffeaa7;
    }
    body.yellow .message-header { color: #e65100; }
    body.yellow .message-content { color: #333; }
    body.yellow .messages { background: #fff8e1; }
    body.yellow .user-info { background: #ffeaa7; color: #e65100; }
    body.yellow .form-group label { color: #e65100; }
    body.yellow .form-group input {
      background: white;
      border-color: #ffeaa7;
      color: #333;
    }
    body.yellow .message-input input {
      background: white;
      border-color: #ffeaa7;
      color: #333;
    }
    body.yellow .btn-secondary { background: #ff9800; color: #333; }
    body.yellow .theme-selector select {
      background: white;
      border-color: #ffeaa7;
      color: #333;
    }
    body.yellow .info-box { background: #fff8e1; }
    body.yellow .info-box h3 { color: #e65100; }
    
    body.red {
      background: linear-gradient(135deg, #f44336 0%, #d32f2f 100%);
    }
    body.red .container { 
      background: white;
      color: #333;
    }
    body.red .header { 
      background: linear-gradient(135deg, #f44336 0%, #d32f2f 100%);
      color: white;
    }
    body.red .btn, body.red .message-input button {
      background: linear-gradient(135deg, #f44336 0%, #d32f2f 100%);
      color: white;
    }
    body.red .message-username { color: #d32f2f; }
    body.red .form-group input:focus { border-color: #d32f2f; }
    body.red .message {
      background: #ffebee;
      border: 1px solid #ffcdd2;
    }
    body.red .message-header { color: #c62828; }
    body.red .message-content { color: #333; }
    body.red .messages { background: #ffebee; }
    body.red .user-info { background: #ffcdd2; color: #c62828; }
    body.red .form-group label { color: #c62828; }
    body.red .form-group input {
      background: white;
      border-color: #ffcdd2;
      color: #333;
    }
    body.red .message-input input {
      background: white;
      border-color: #ffcdd2;
      color: #333;
    }
    body.red .btn-secondary { background: #d32f2f; color: white; }
    body.red .theme-selector select {
      background: white;
      border-color: #ffcdd2;
      color: #333;
    }
    body.red .info-box { background: #ffebee; }
    body.red .info-box h3 { color: #c62828; }
    
    body.purple {
      background: linear-gradient(135deg, #9C27B0 0%, #7B1FA2 100%);
    }
    body.purple .container { 
      background: white;
      color: #333;
    }
    body.purple .header { 
      background: linear-gradient(135deg, #9C27B0 0%, #7B1FA2 100%);
      color: white;
    }
    body.purple .btn, body.purple .message-input button {
      background: linear-gradient(135deg, #9C27B0 0%, #7B1FA2 100%);
      color: white;
    }
    body.purple .message-username { color: #7B1FA2; }
    body.purple .form-group input:focus { border-color: #7B1FA2; }
    body.purple .message {
      background: #f3e5f5;
      border: 1px solid #e1bee7;
    }
    body.purple .message-header { color: #6a1b9a; }
    body.purple .message-content { color: #333; }
    body.purple .messages { background: #f3e5f5; }
    body.purple .user-info { background: #e1bee7; color: #6a1b9a; }
    body.purple .form-group label { color: #6a1b9a; }
    body.purple .form-group input {
      background: white;
      border-color: #e1bee7;
      color: #333;
    }
    body.purple .message-input input {
      background: white;
      border-color: #e1bee7;
      color: #333;
    }
    body.purple .btn-secondary { background: #7B1FA2; color: white; }
    body.purple .theme-selector select {
      background: white;
      border-color: #e1bee7;
      color: #333;
    }
    body.purple .info-box { background: #f3e5f5; }
    body.purple .info-box h3 { color: #6a1b9a; }
    
    body.orange {
      background: linear-gradient(135deg, #FF5722 0%, #E64A19 100%);
    }
    body.orange .container { 
      background: white;
      color: #333;
    }
    body.orange .header { 
      background: linear-gradient(135deg, #FF5722 0%, #E64A19 100%);
      color: white;
    }
    body.orange .btn, body.orange .message-input button {
      background: linear-gradient(135deg, #FF5722 0%, #E64A19 100%);
      color: white;
    }
    body.orange .message-username { color: #e64a19; }
    body.orange .form-group input:focus { border-color: #e64a19; }
    body.orange .message {
      background: #fbe9e7;
      border: 1px solid #ffccbc;
    }
    body.orange .message-header { color: #d84315; }
    body.orange .message-content { color: #333; }
    body.orange .messages { background: #fbe9e7; }
    body.orange .user-info { background: #ffccbc; color: #d84315; }
    body.orange .form-group label { color: #d84315; }
    body.orange .form-group input {
      background: white;
      border-color: #ffccbc;
      color: #333;
    }
    body.orange .message-input input {
      background: white;
      border-color: #ffccbc;
      color: #333;
    }
    body.orange .btn-secondary { background: #e64a19; color: white; }
    body.orange .theme-selector select {
      background: white;
      border-color: #ffccbc;
      color: #333;
    }
    body.orange .info-box { background: #fbe9e7; }
    body.orange .info-box h3 { color: #d84315; }
    
    body.green {
      background: linear-gradient(135deg, #4CAF50 0%, #388E3C 100%);
    }
    body.green .container { 
      background: white;
      color: #333;
    }
    body.green .header { 
      background: linear-gradient(135deg, #4CAF50 0%, #388E3C 100%);
      color: white;
    }
    body.green .btn, body.green .message-input button {
      background: linear-gradient(135deg, #4CAF50 0%, #388E3C 100%);
      color: white;
    }
    body.green .message-username { color: #388e3c; }
    body.green .form-group input:focus { border-color: #388e3c; }
    body.green .message {
      background: #e8f5e8;
      border: 1px solid #c8e6c9;
    }
    body.green .message-header { color: #2e7d32; }
    body.green .message-content { color: #333; }
    body.green .messages { background: #e8f5e8; }
    body.green .user-info { background: #c8e6c9; color: #2e7d32; }
    body.green .form-group label { color: #2e7d32; }
    body.green .form-group input {
      background: white;
      border-color: #c8e6c9;
      color: #333;
    }
    body.green .message-input input {
      background: white;
      border-color: #c8e6c9;
      color: #333;
    }
    body.green .btn-secondary { background: #388e3c; color: white; }
    body.green .theme-selector select {
      background: white;
      border-color: #c8e6c9;
      color: #333;
    }
    body.green .info-box { background: #e8f5e8; }
    body.green .info-box h3 { color: #2e7d32; }
    
    body.brown {
      background: linear-gradient(135deg, #795548 0%, #5D4037 100%);
    }
    body.brown .container { 
      background: #fafafa;
      color: #333;
    }
    body.brown .header { 
      background: linear-gradient(135deg, #795548 0%, #5D4037 100%);
      color: white;
    }
    body.brown .btn, body.brown .message-input button {
      background: linear-gradient(135deg, #795548 0%, #5D4037 100%);
      color: white;
    }
    body.brown .message-username { color: #5d4037; }
    body.brown .form-group input:focus { border-color: #5d4037; }
    body.brown .message {
      background: #efebe9;
      border: 1px solid #d7ccc8;
    }
    body.brown .message-header { color: #4e342e; }
    body.brown .message-content { color: #333; }
    body.brown .messages { background: #efebe9; }
    body.brown .user-info { background: #d7ccc8; color: #4e342e; }
    body.brown .form-group label { color: #4e342e; }
    body.brown .form-group input {
      background: white;
      border-color: #d7ccc8;
      color: #333;
    }
    body.brown .message-input input {
      background: white;
      border-color: #d7ccc8;
      color: #333;
    }
    body.brown .btn-secondary { background: #5d4037; color: white; }
    body.brown .theme-selector select {
      background: white;
      border-color: #d7ccc8;
      color: #333;
    }
    body.brown .info-box { background: #efebe9; }
    body.brown .info-box h3 { color: #4e342e; }
    
    body.magenta {
      background: linear-gradient(135deg, #E91E63 0%, #C2185B 100%);
    }
    body.magenta .container { 
      background: white;
      color: #333;
    }
    body.magenta .header { 
      background: linear-gradient(135deg, #E91E63 0%, #C2185B 100%);
      color: white;
    }
    body.magenta .btn, body.magenta .message-input button {
      background: linear-gradient(135deg, #E91E63 0%, #C2185B 100%);
      color: white;
    }
    body.magenta .message-username { color: #c2185b; }
    body.magenta .form-group input:focus { border-color: #c2185b; }
    body.magenta .message {
      background: #fce4ec;
      border: 1px solid #f8bbd9;
    }
    body.magenta .message-header { color: #ad1457; }
    body.magenta .message-content { color: #333; }
    body.magenta .messages { background: #fce4ec; }
    body.magenta .user-info { background: #f8bbd9; color: #ad1457; }
    body.magenta .form-group label { color: #ad1457; }
    body.magenta .form-group input {
      background: white;
      border-color: #f8bbd9;
      color: #333;
    }
    body.magenta .message-input input {
      background: white;
      border-color: #f8bbd9;
      color: #333;
    }
    body.magenta .btn-secondary { background: #c2185b; color: white; }
    body.magenta .theme-selector select {
      background: white;
      border-color: #f8bbd9;
      color: #333;
    }
    body.magenta .info-box { background: #fce4ec; }
    body.magenta .info-box h3 { color: #ad1457; }
    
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
        Access this chat room from any device on: <strong>#{Socket.gethostname}:8888</strong>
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
            // Instant refresh to show new message immediately
            location.reload();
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
        
        console.log('Changing theme to:', selectedTheme);
        console.log('Current body classes before:', body.className);
        
        // Save preference to localStorage
        localStorage.setItem('chatTheme', selectedTheme);
        
        // Remove all existing theme classes
        body.classList.remove('light', 'dark', 'blue', 'yellow', 'red', 'purple', 'orange', 'green', 'brown', 'magenta');
        
        // Add selected theme class if not default
        if (selectedTheme !== 'default') {
          body.classList.add(selectedTheme);
          console.log('Added theme class:', selectedTheme);
        }
        
        console.log('Current body classes after:', body.className);
      }
      
      // Load saved theme on page load
      function loadTheme() {
        const savedTheme = localStorage.getItem('chatTheme');
        if (savedTheme) {
          const themeSelect = document.getElementById('theme-select');
          themeSelect.value = savedTheme;
          
          // Apply theme without refresh on initial load
          const body = document.body;
          body.classList.remove('light', 'dark', 'blue', 'yellow', 'red', 'purple', 'orange', 'green', 'brown', 'magenta');
          if (savedTheme !== 'default') {
            body.classList.add(savedTheme);
          }
        }
      }
      
      // Load theme when page loads
      loadTheme();
    </script>
  CONTENT
  
  generate_html(content, session_id)
end

# Store server process info for cleanup
$server_pid = Process.pid
$server_port = 8888

# Cleanup function to close all servers
def cleanup_servers
  puts "\nCleaning up all servers..."
  
  # Kill any Ruby processes using PowerShell
  ruby_processes = `powershell "Get-Process ruby -ErrorAction SilentlyContinue | Select-Object Id"`
  if !ruby_processes.strip.empty?
    puts "Terminating Ruby processes..."
    system("powershell \"Get-Process ruby -ErrorAction SilentlyContinue | Stop-Process -Force\"")
  end
  
  # Force close any remaining connections on ports 8888 and 5555
  port_8888 = `netstat -ano | findstr :8888 | findstr LISTENING`
  if !port_8888.strip.empty?
    puts "Closing connections on port 8888..."
    system("powershell \"Get-NetTCPConnection -LocalPort 8888 -ErrorAction SilentlyContinue | ForEach-Object { Stop-Process -Id $_.OwningProcess -Force }\"")
  end
  
  port_5555 = `netstat -ano | findstr :5555 | findstr LISTENING`
  if !port_5555.strip.empty?
    puts "Closing connections on port 5555..."
    system("powershell \"Get-NetTCPConnection -LocalPort 5555 -ErrorAction SilentlyContinue | ForEach-Object { Stop-Process -Id $_.OwningProcess -Force }\"")
  end
  
  puts "Cleanup complete. All servers closed."
end

# Set up signal handlers for graceful shutdown
Signal.trap('INT') do
  puts "\nReceived interrupt signal. Shutting down..."
  cleanup_servers
  puts "\nRestarting server automatically..."
  exec("ruby", __FILE__)
end

Signal.trap('TERM') do
  puts "\nReceived termination signal. Shutting down..."
  cleanup_servers
  puts "\nRestarting server automatically..."
  exec("ruby", __FILE__)
end

# Simple HTTP server with proper HTTP response format
begin
  server = TCPServer.new('0.0.0.0', 8888)
  puts "Starting Con-Chit on http://localhost:8888"
  puts "Access from other devices: http://#{Socket.gethostname}:8888"
  puts "Press Ctrl+C to stop all servers"
rescue Errno::EADDRINUSE
  puts "Port 8888 is already in use. Cleaning up existing servers..."
  cleanup_servers
  sleep 1
  retry
end

loop do
  client = server.accept
  Thread.new do
    request_line = client.gets
    next unless request_line
    
    method, path, _ = request_line.split(' ')
    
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
      if method == 'POST'
        data = JSON.parse(body)
        username = $sessions[session_id]
        content = data['content']
        
        if username && content && !content.strip.empty?
          message = add_message(username, content.strip)
          ['200 OK', { 'Content-Type' => 'application/json' }, { success: true, message: message }.to_json]
        else
          ['400 Bad Request', { 'Content-Type' => 'application/json' }, { success: false, error: 'Message content required' }.to_json]
        end
      else
        last_id = path.match(/last_id=(\d+)/)&.[](1)&.to_i || 0
        new_messages = $messages.select { |msg| msg[:id] > last_id }
        ['200 OK', { 'Content-Type' => 'application/json' }, new_messages.to_json]
      end
      
    else
      ['404 Not Found', { 'Content-Type' => 'text/html' }, 'Not Found']
    end
    
    # Send response with proper HTTP format
    response_body = response[2]
    response_headers = response[1].map { |k, v| "#{k}: #{v}" }.join("\r\n")
    
    client.puts "HTTP/1.1 #{response[0]}"
    client.puts response_headers
    client.puts "Content-Length: #{response_body.bytesize}"
    client.puts "Connection: close"
    client.puts ""
    client.print response_body
    client.close
  end
end
