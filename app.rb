require_relative 'config/application'

# Set up Sinatra to run directly
ConChitApp.set :bind, '0.0.0.0'
ConChitApp.set :port, 3000
ConChitApp.set :server, 'webrick'

puts "Starting Con-Chit on http://localhost:3000"
puts "Access from other devices: http://0.0.0.0:3000"

# Start the application
ConChitApp.run!
