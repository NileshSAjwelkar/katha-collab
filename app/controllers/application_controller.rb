class ApplicationController < ActionController::Base
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  # Include toast notification functionality
  include Toastable

  # Devise parameter sanitization
  before_action :authenticate_user!
  before_action :configure_permitted_parameters, if: :devise_controller?

  # Add helper method to access flash toast data in views
  helper_method :flash_toast_data

  protected

  def flash_toast_data
    flash[:toast]&.with_indifferent_access
  end

  def configure_permitted_parameters
    devise_parameter_sanitizer.permit(:sign_up, keys: [ :username, :email ])
    devise_parameter_sanitizer.permit(:account_update, keys: [ :username, :email ])
    devise_parameter_sanitizer.permit(:sign_in, keys: [ :login ])

    # Debug logging
    Rails.logger.debug "Permitted parameters for sign_up: #{devise_parameter_sanitizer.sanitize(:sign_up)}" if params[:user]
  end

  # Toast notification broadcasting method - made as class method for model access
  def self.broadcast_toast_to_user(user, message, type: "info", title: nil, duration: 5000)
    Rails.logger.info "=== BROADCASTING TOAST to user #{user.id}: #{title} - #{message} ==="

    toast_id = SecureRandom.hex(8)
    toast_html = ApplicationController.render(
      partial: "shared/toast",
      locals: {
        toast_id: toast_id,
        message: message,
        title: title,
        type: type,
        duration: duration
      }
    )

    Rails.logger.info "=== TOAST HTML GENERATED: #{toast_html.length} characters ==="

    Turbo::StreamsChannel.broadcast_append_to(
      "user_#{user.id}_notifications",
      target: "toast_container",
      html: toast_html
    )

    Rails.logger.info "=== TOAST BROADCAST COMPLETED ==="
  end

  protected

  # Instance method that delegates to class method
  def broadcast_toast_to_user(user, message, type: "info", title: nil, duration: 5000)
    self.class.broadcast_toast_to_user(user, message, type: type, title: title, duration: duration)
  end
end
