# Con-Chit - Rails-like Local Chat Application

A Ruby web application with Rails-like MVC architecture for real-time local Wi-Fi chat. Built with Sinatra but organized following Rails conventions.

## Architecture

This application follows Ruby on Rails MVC pattern:

- **Models**: `app/models/` - Data structures and business logic
- **Views**: `app/views/` - ERB templates for user interface  
- **Controllers**: `app/controllers/` - Handle HTTP requests and responses
- **Config**: `config/` - Application configuration and setup

## Features

- **Rails-like Structure**: MVC architecture with proper separation of concerns
- **No Registration Required**: Just enter your name and start chatting
- **Real-time Updates**: Messages appear instantly for all users (via polling)
- **Local Network Access**: Works with any device on the same Wi-Fi
- **Session Management**: User sessions handled like Rails
- **Modern UI**: Clean, responsive chat interface with gradient design
- **Message History**: Shows recent chat history for new users
- **API Endpoints**: RESTful API for message management

## How to Use

### For the Host:
1. Double-click `start.bat` to launch the chat server
2. The server will start on `http://localhost:3000`
3. Share your local IP address with others on the same Wi-Fi network

### For Other Users:
1. Open a web browser
2. Navigate to `http://[HOST_IP]:3000` (replace [HOST_IP] with the host's IP address)
3. Enter your name and start chatting

## Finding Your Local IP Address

### Windows:
1. Open Command Prompt
2. Type `ipconfig` and press Enter
3. Look for "IPv4 Address" under your Wi-Fi adapter
4. Share this address with others (e.g., `192.168.1.100:3000`)

### Mac:
1. Open System Preferences > Network
2. Select your Wi-Fi connection
3. Your IP address will be displayed

## Technical Details

- **Framework**: Sinatra (with Rails-like architecture)
- **Real-time**: HTTP polling (1-second intervals)
- **Storage**: In-memory message storage (last 50 messages)
- **Port**: 3000 (configurable in `config/application.rb`)
- **Network**: Binds to all interfaces (0.0.0.0) for local access
- **Sessions**: Sinatra sessions for user management
- **Views**: ERB templates with Rails-style layouts

## File Structure

```
con-chit-rails/
app.rb                    # Application entry point
start.bat                 # Windows startup script
README.md                 # This file

app/
  controllers/
    chat_controller.rb    # Chat-related actions
  models/
    message.rb           # Message model with storage logic
  views/
    application.erb      # Main layout template
    index.erb           # Login page
    chat/
      index.erb         # Chat room view

config/
  application.rb         # Main application configuration
```

## API Endpoints

- `GET /` - Login page or redirect to chat
- `POST /login` - Authenticate user
- `GET /logout` - Clear session
- `GET /chat` - Main chat interface
- `GET /api/messages` - Get new messages since last_id
- `POST /api/messages` - Post new message
- `GET /api/status` - Health check and status

## Requirements

- Ruby 2.0 or higher
- Sinatra gem (`gem install sinatra`)

## Starting the Application

### Option 1: Use the batch file (Windows)
```
Double-click start.bat
```

### Option 2: Run manually
```bash
cd con-chit-rails
ruby app.rb
```

## Security Notes

- This application is designed for trusted local networks only
- Messages are stored temporarily in memory only
- Session-based authentication (no user accounts)
- No encryption - use only on secure, trusted Wi-Fi networks

## Rails-like Features

- **MVC Pattern**: Proper separation of models, views, and controllers
- **Convention over Configuration**: Standard file naming and organization
- **RESTful Routes**: Clean API endpoints following REST principles
- **Session Management**: User sessions like Rails
- **Helper Methods**: View helpers for common functionality
- **Before Filters**: Authentication checks before controller actions

## Customization

You can customize the application by editing the relevant files:

- **Port/Network**: Edit `config/application.rb`
- **Message Limits**: Edit `app/models/message.rb`
- **Polling Frequency**: Edit `app/views/chat/index.erb`
- **Styling**: Edit `app/views/application.erb`
- **Routes**: Edit controller files

## Troubleshooting

**Firewall Issues**: If others can't connect, check your firewall settings to allow port 3000.

**Network Access**: Ensure all devices are on the same Wi-Fi network and can ping each other.

**Port Conflicts**: If port 3000 is already in use, change it in `config/application.rb`.

Enjoy chatting with Con-Chit Rails!
