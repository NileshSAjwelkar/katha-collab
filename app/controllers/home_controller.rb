class HomeController < ApplicationController
  skip_before_action :authenticate_user!, only: [:index]
  
  def index
  end

  def test_toast
    if user_signed_in?
      toast_type = params[:type] || 'info'
      
      case toast_type
      when 'turn'
        broadcast_toast_to_user(current_user, "It's your turn to add to the story.", type: 'turn', title: 'Your Turn!')
      when 'success'
        broadcast_toast_to_user(current_user, 'This is a success message.', type: 'success', title: 'Success!')
      when 'error'
        broadcast_toast_to_user(current_user, 'This is an error message.', type: 'error', title: 'Error!')
      when 'warning'
        broadcast_toast_to_user(current_user, 'This is a warning message.', type: 'warning', title: 'Warning!')
      when 'info'
        broadcast_toast_to_user(current_user, 'This is an info message.', type: 'info', title: 'Information')
      end
      
      flash[:notice] = "#{toast_type.titleize} toast sent!"
    else
      flash[:alert] = "Please log in to test toasts"
    end
    
    redirect_to root_path
  end
end
