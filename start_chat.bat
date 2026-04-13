@echo off
echo Starting Con-Chit Simple Chat Application...
echo.
echo The chat server will start on: http://localhost:8888
echo Other users on the same Wi-Fi can access it using: http://192.168.1.2:8888
echo.
echo Press Ctrl+C to stop and restart server automatically
echo.

REM Clean up any existing servers first
ruby cleanup_servers.rb

REM Start the main server with automatic cleanup and restart
ruby working_chat.rb

REM If server exits unexpectedly, offer restart option
echo.
echo Server stopped. Would you like to restart? (Y/N)
set /p choice=
if /i "%choice%"=="Y" (
    echo Restarting server...
    ruby cleanup_servers.rb --restart
)

pause
