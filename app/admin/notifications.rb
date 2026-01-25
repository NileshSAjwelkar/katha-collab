ActiveAdmin.register Notification do
  # Permitted parameters for create and update
  permit_params :user_id, :notifiable_type, :notifiable_id, :notification_type, :message, :read_at

  # Index page configuration
  index do
    selectable_column
    id_column
    column :user do |notification|
      link_to notification.user.username, admin_user_path(notification.user)
    end
    column :notification_type do |notification|
      status_tag notification.notification_type.humanize, class: notification.notification_type
    end
    column :message do |notification|
      truncate(notification.message, length: 80)
    end
    column :notifiable do |notification|
      if notification.notifiable
        case notification.notifiable_type
        when "Story"
          link_to notification.notifiable.title, admin_story_path(notification.notifiable)
        when "StoryContribution"
          link_to "Contribution ##{notification.notifiable.id}", admin_story_contribution_path(notification.notifiable)
        else
          "#{notification.notifiable_type} ##{notification.notifiable_id}"
        end
      else
        "Deleted"
      end
    end
    column :read_at do |notification|
      if notification.read_at
        status_tag "Read", class: "ok"
      else
        status_tag "Unread", class: "error"
      end
    end
    column :created_at
    actions
  end

  # Show page configuration
  show do
    attributes_table do
      row :id
      row :user do |notification|
        link_to notification.user.username, admin_user_path(notification.user)
      end
      row :notification_type do |notification|
        status_tag notification.notification_type.humanize, class: notification.notification_type
      end
      row :message
      row :notifiable do |notification|
        if notification.notifiable
          case notification.notifiable_type
          when "Story"
            link_to notification.notifiable.title, admin_story_path(notification.notifiable)
          when "StoryContribution"
            link_to "View Contribution", admin_story_contribution_path(notification.notifiable)
          else
            "#{notification.notifiable_type} ##{notification.notifiable_id}"
          end
        else
          "Deleted"
        end
      end
      row :read_at do |notification|
        if notification.read_at
          "Read at #{notification.read_at}"
        else
          status_tag "Unread", class: "error"
        end
      end
      row :created_at
      row :updated_at
    end
  end

  # Form configuration
  form do |f|
    f.inputs "Notification Details" do
      f.input :user, as: :select, collection: User.all.map { |u| [u.username, u.id] }
      f.input :notification_type, as: :select, collection: [
        ["User Joined", "user_joined"],
        ["User Left", "user_left"],
        ["Ready to Start", "ready_to_start"],
        ["Session Started", "session_started"],
        ["Session Ended", "session_ended"],
        ["Turn Notification", "turn_notification"],
        ["Story Contribution", "story_contribution"]
      ]
      f.input :message, as: :text
      f.input :notifiable_type, as: :select, collection: ["Story", "StoryContribution"]
      f.input :notifiable_id
      f.input :read_at, as: :datetime_picker
    end
    f.actions
  end

  # Filters
  filter :user, as: :select, collection: -> { User.all.map { |u| [u.username, u.id] } }
  filter :notification_type, as: :select, collection: [
    ["User Joined", "user_joined"],
    ["User Left", "user_left"],
    ["Ready to Start", "ready_to_start"],
    ["Session Started", "session_started"],
    ["Session Ended", "session_ended"],
    ["Turn Notification", "turn_notification"],
    ["Story Contribution", "story_contribution"]
  ]
  filter :read_at
  filter :created_at

  # Scopes
  scope :all, default: true
  scope :unread do |notifications|
    notifications.where(read_at: nil)
  end
  scope :read do |notifications|
    notifications.where.not(read_at: nil)
  end
  scope "Recent (24h)", :recent do |notifications|
    notifications.where("created_at >= ?", 24.hours.ago)
  end

  # Batch actions
  batch_action :mark_as_read do |ids|
    Notification.find(ids).each(&:mark_as_read!)
    redirect_to collection_path, notice: "Notifications marked as read!"
  end

  batch_action :destroy, confirm: "Are you sure you want to delete these notifications?" do |ids|
    Notification.find(ids).each(&:destroy)
    redirect_to collection_path, notice: "Notifications deleted successfully!"
  end
end
