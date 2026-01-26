module ApplicationCable
  class Connection < ActionCable::Connection::Base
    identified_by :current_user

    def connect
      self.current_user = find_verified_user
      logger.add_tags "ActionCable", "User #{current_user.id}"
      logger.info "✅ Action Cable connected for user: #{current_user.email}"
    rescue => e
      logger.error "❌ Action Cable connection failed: #{e.message}"
      logger.error e.backtrace.join("\n")
      reject_unauthorized_connection
    end

    private

    def find_verified_user
      # Try multiple authentication methods
      user = nil
      
      # Method 1: Check Warden (Devise)
      if env['warden']&.authenticated?(:user)
        user = env['warden'].user(:user)
        logger.info "🔐 User authenticated via Warden: #{user.id}" if user
      end
      
      # Method 2: Check session (fallback)
      unless user
        if session = request.session
          user_id = session['warden.user.user.key']&.first&.first
          user = User.find_by(id: user_id) if user_id
          logger.info "🔐 User authenticated via session: #{user.id}" if user
        end
      end
      
      if user
        logger.info "✅ Authentication successful for user: #{user.email}"
        return user
      else
        logger.error "❌ No authenticated user found"
        raise "Authentication failed"
      end
    end
  end
end