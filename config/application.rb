require 'sinatra'
require 'json'
require 'thread'

class ConChitApp < Sinatra::Application
  configure do
    set :bind, '0.0.0.0'  # Bind to all interfaces for local network access
    set :port, 3000
    set :public_folder, File.dirname(__FILE__) + '/../public'
    set :views, File.dirname(__FILE__) + '/../app/views'
  end

  # Enable sessions
  enable :sessions

  # Helper methods
  helpers do
    def current_user
      session[:username]
    end

    def logged_in?
      !current_user.nil?
    end
  end

  # Before filter - redirect to login if not logged in (except for login page)
  before do
    pass if request.path_info == '/' || request.path_info == '/login'
    redirect to('/') unless logged_in?
  end

  # Root route - show login or redirect to chat
  get '/' do
    if logged_in?
      redirect to('/chat')
    else
      erb :index, layout: :application
    end
  end

  # Login action
  post '/login' do
    username = params[:username]&.strip
    if username && !username.empty? && username.length <= 20
      session[:username] = username
      redirect to('/chat')
    else
      @error = "Please enter a valid name (max 20 characters)"
      erb :index, layout: :application
    end
  end

  # Logout action
  get '/logout' do
    session.clear
    redirect to('/')
  end
end

# Load all models
Dir[File.dirname(__FILE__) + '/../app/models/*.rb'].each { |file| require file }

# Load all controllers
Dir[File.dirname(__FILE__) + '/../app/controllers/*.rb'].each { |file| require file }
