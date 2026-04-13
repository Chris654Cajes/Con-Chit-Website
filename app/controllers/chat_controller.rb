class ChatController < ConChitApp
  # Show chat room
  get '/chat' do
    @messages = Message.all
    @username = current_user
    erb :'chat/index', layout: :application
  end

  # API endpoint to get new messages
  get '/api/messages' do
    content_type :json
    last_id = params[:last_id].to_i || 0
    new_messages = Message.since(last_id)
    new_messages.map(&:to_hash).to_json
  end

  # API endpoint to post a message
  post '/api/messages' do
    content_type :json
    
    begin
      data = JSON.parse(request.body.read)
      username = current_user
      content = data['content']
      
      if username && !username.strip.empty? && content && !content.strip.empty?
        message = Message.create(username, content.strip)
        { success: true, message: message.to_hash }.to_json
      else
        { success: false, error: 'Message content required' }.to_json
      end
    rescue JSON::ParserError
      { success: false, error: 'Invalid JSON' }.to_json
    end
  end

  # Health check endpoint
  get '/api/status' do
    content_type :json
    {
      status: 'ok',
      user: current_user,
      total_messages: Message.all.length,
      last_message_id: Message.last_id
    }.to_json
  end
end
