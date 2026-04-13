class Message
  @@messages = []
  @@id_counter = 1
  @@lock = Mutex.new

  attr_reader :id, :username, :content, :timestamp

  def initialize(username, content)
    @@lock.synchronize do
      @id = @@id_counter
      @@id_counter += 1
      @username = username
      @content = content
      @timestamp = Time.now.strftime("%H:%M:%S")
    end
  end

  def self.all
    @@lock.synchronize { @@messages.dup }
  end

  def self.create(username, content)
    @@lock.synchronize do
      message = new(username, content)
      @@messages << message
      
      # Keep only last 50 messages to prevent memory issues
      @@messages = @@messages.last(50) if @@messages.length > 50
      
      message
    end
  end

  def self.since(last_id)
    all.select { |msg| msg.id > last_id }
  end

  def self.last_id
    @@lock.synchronize { @@messages.empty? ? 0 : @@messages.last.id }
  end

  def to_hash
    {
      id: id,
      username: username,
      content: content,
      timestamp: timestamp
    }
  end

  def to_json(*args)
    to_hash.to_json(*args)
  end
end
