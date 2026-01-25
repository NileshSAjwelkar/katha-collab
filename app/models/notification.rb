class Notification < ApplicationRecord
  belongs_to :user
  belongs_to :notifiable, polymorphic: true

  validates :notification_type, presence: true
  validates :message, presence: true

  scope :unread, -> { where(read_at: nil) }
  scope :read, -> { where.not(read_at: nil) }
  scope :recent, -> { order(created_at: :desc) }

  # Turbo Stream callbacks for real-time updates
  after_create_commit :broadcast_notification_created
  after_update_commit :broadcast_notification_updated

  def read?
    read_at.present?
  end

  def mark_as_read!
    update!(read_at: Time.current) unless read?
  end

  def unread?
    !read?
  end

  private

  def broadcast_notification_created
    broadcast_update_to_user
  end

  def broadcast_notification_updated
    broadcast_update_to_user
  end

  def broadcast_update_to_user
    # Update both desktop and mobile notification counters in the sidebar
    broadcast_replace_to(
      "user_#{user_id}_notifications",
      target: "notification_counter_desktop",
      partial: "shared/notification_counter",
      locals: { user: user }
    )

    broadcast_replace_to(
      "user_#{user_id}_notifications",
      target: "notification_counter_mobile",
      partial: "shared/notification_counter",
      locals: { user: user }
    )

    # Update the notifications list if user is on notifications page
    broadcast_replace_to(
      "user_#{user_id}_notifications",
      target: "notifications_list",
      partial: "notifications/notifications_list",
      locals: { notifications: user.notifications.includes(:notifiable).order(created_at: :desc).limit(50) }
    )

    # Update the mark all read button
    broadcast_replace_to(
      "user_#{user_id}_notifications",
      target: "mark_all_read_button",
      partial: "notifications/mark_all_read_button",
      locals: { notifications: user.notifications.includes(:notifiable).order(created_at: :desc).limit(50) }
    )
  end

  # Ransack configuration for ActiveAdmin search functionality
  def self.ransackable_attributes(auth_object = nil)
    ["created_at", "id", "id_value", "message", "notification_type", "notifiable_type", "notifiable_id", "read_at", "title", "updated_at"]
  end

  def self.ransackable_associations(auth_object = nil)
    ["user"]
  end
end
