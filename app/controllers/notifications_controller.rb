class NotificationsController < ApplicationController
  before_action :authenticate_user!

  def index
    @notifications = current_user.notifications
                                .includes(:notifiable)
                                .order(created_at: :desc)
                                .limit(50)

    # Mark all notifications as read when viewing the index
    # This will trigger the after_update_commit callback to broadcast updates
    current_user.notifications.unread.find_each(&:mark_as_read!)
  end

  def mark_as_read
    @notification = current_user.notifications.find(params[:id])
    @notification.mark_as_read!

    respond_to do |format|
      format.html { redirect_back(fallback_location: notifications_path) }
      format.turbo_stream # Will use the default turbo_stream template if needed
    end
  end

  def mark_all_as_read
    # Mark all as read using individual calls to trigger callbacks
    current_user.notifications.unread.find_each(&:mark_as_read!)

    respond_to do |format|
      format.html { redirect_to notifications_path, notice: "All notifications marked as read." }
      format.turbo_stream # Will use the default turbo_stream template if needed
    end
  end

  def count
    count = current_user.notifications.unread.count

    respond_to do |format|
      format.json { render json: { count: count } }
    end
  end
end
