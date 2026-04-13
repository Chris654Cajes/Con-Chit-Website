#!/usr/bin/env ruby

# Cleanup script to close all chat servers
def cleanup_servers(restart = false)
  puts "Cleaning up all chat servers..."
  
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
  
  puts "Cleanup complete!"
  
  # Restart server if requested
  if restart
    puts "\nRestarting server automatically..."
    sleep 1
    exec("ruby working_chat.rb")
  end
end

# Check if restart argument was passed
if ARGV.include?("--restart")
  cleanup_servers(true)
else
  cleanup_servers
end
