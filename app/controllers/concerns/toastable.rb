# ToastMixin - Add toast notification functionality to controllers
# 
# Usage in controllers:
#   class HomeController < ApplicationController
#     include Toastable
#
#     def some_action
#       flash_toast("Success message", "Success!", "success")
#       # or use convenience methods:
#       flash_success("Operation completed successfully!")
#       flash_error("Something went wrong!")
#     end
#   end

module Toastable
  extend ActiveSupport::Concern

  # Set flash data that will trigger JavaScript toast on page load
  def flash_toast(message, title = nil, type = "info", duration = 5000)
    flash[:toast] = {
      message: message,
      title: title,
      type: type,
      duration: duration
    }
  end

  # Convenience methods for common toast types
  def flash_success(message, title = "Success!")
    flash_toast(message, title, "success", 4000)
  end

  def flash_error(message, title = "Error!")
    flash_toast(message, title, "error", 6000)
  end

  def flash_warning(message, title = "Warning!")
    flash_toast(message, title, "warning", 5000)
  end

  def flash_info(message, title = "Info")
    flash_toast(message, title, "info", 4000)
  end

  # For real-time notifications via Turbo Streams
  def broadcast_toast(target, message, title = nil, type = "info", duration = 5000)
    render turbo_stream: turbo_stream.append(target, "
      <script>
        if (window.showToast) {
          window.showToast('#{j(message)}', '#{j(title)}', '#{type}', #{duration});
        } else {
          console.error('showToast not available');
        }
      </script>
    ")
  end

  # Broadcast convenience methods
  def broadcast_success(target, message, title = "Success!")
    broadcast_toast(target, message, title, "success", 4000)
  end

  def broadcast_error(target, message, title = "Error!")
    broadcast_toast(target, message, title, "error", 6000)
  end

  def broadcast_warning(target, message, title = "Warning!")
    broadcast_toast(target, message, title, "warning", 5000)
  end

  def broadcast_info(target, message, title = "Info")
    broadcast_toast(target, message, title, "info", 4000)
  end

  # Stimulus toast broadcasting methods - trigger via Turbo Stream
  def broadcast_stimulus_toast(target, message, title = nil, type = "info", duration = 5000)
    render turbo_stream: turbo_stream.append(target, "
      <div data-controller='toast-notifications'
           data-toast-notifications-message-value='#{j(message)}'
           data-toast-notifications-title-value='#{j(title)}'
           data-toast-notifications-type-value='#{type}'
           data-toast-notifications-duration-value='#{duration}'>
      </div>
    ")
  end

  # Stimulus convenience methods
  def broadcast_stimulus_success(target, message, title = "Success!")
    broadcast_stimulus_toast(target, message, title, "success", 4000)
  end

  def broadcast_stimulus_error(target, message, title = "Error!")
    broadcast_stimulus_toast(target, message, title, "error", 6000)
  end

  def broadcast_stimulus_warning(target, message, title = "Warning!")
    broadcast_stimulus_toast(target, message, title, "warning", 5000)
  end

  def broadcast_stimulus_info(target, message, title = "Info")
    broadcast_stimulus_toast(target, message, title, "info", 4000)
  end
end