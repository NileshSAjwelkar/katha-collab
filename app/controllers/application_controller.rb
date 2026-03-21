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
    Rails.logger.info "=== BROADCASTING TOAST to user #{user.id}: title='#{title}' message='#{message}' type='#{type}' duration=#{duration} ==="

    # Defensive: skip sending if message is blank
    if message.blank?
      Rails.logger.warn "[TOAST] Skipped sending toast to user #{user.id} because message is blank. Title: #{title.inspect}"
      return
    end

    # HTML-escape the values for safe embedding in data attributes
    escaped_message = ERB::Util.html_escape(message.to_s)
    escaped_title = ERB::Util.html_escape((title || "").to_s)
    escaped_type = ERB::Util.html_escape(type.to_s)

    # Use a data-attribute trigger element instead of <script> tags.
    # A MutationObserver on #toast_container picks this up, fires the toast,
    # and immediately removes the element so it never persists in the DOM/cache.
    toast_html = "<div data-toast-trigger data-toast-message=\"#{escaped_message}\" data-toast-title=\"#{escaped_title}\" data-toast-type=\"#{escaped_type}\" data-toast-duration=\"#{duration}\" style=\"display:none\"></div>"

    Rails.logger.info "=== TOAST HTML: #{toast_html} ==="

    # Broadcast via Turbo Stream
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
