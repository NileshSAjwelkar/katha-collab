module ApplicationCable
  class Connection < ActionCable::Connection::Base
    identified_by :current_user

    def connect
      self.current_user = find_verified_user
      logger.add_tags "ActionCable", "User #{current_user.id}"
      logger.info "Connected user: #{current_user.email}"
    end

    private

    def find_verified_user
      # Check if user is authenticated via Devise (Warden)
      if env['warden']&.authenticated?(:user)
        user = env['warden'].user(:user)
        logger.info "User authenticated via Warden: #{user.id}"
        return user
      end

      logger.error "User authentication failed for Action Cable"
      reject_unauthorized_connection
    end
  end
end