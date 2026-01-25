ActiveAdmin.register Notification do
  
  # Permitted parameters
  permit_params :user_id, :notifiable_type, :notifiable_id, :notification_type, 
                :title, :message, :read_at
  
  # Index page configuration
  index do
    selectable_column
    id_column
    column :user do |notification|
      link_to notification.user.email, admin_user_path(notification.user)
    end
    column :title
    column :message do |notification|
      truncate(notification.message, length: 80)
    end
    column :notification_type
    column :notifiable_type
    column "Read?" do |notification|
      notification.read_at.present? ? "Yes" : "No"
    end
    column :read_at
    column :created_at
    actions
  end
  
  # Show page configuration
  show do
    attributes_table do
      row :id
      row :user do |notification|
        link_to notification.user.email, admin_user_path(notification.user)
      end
      row :title
      row :message
      row :notification_type
      row :notifiable_type
      row :notifiable_id
      row :read_at
      row :created_at
      row :updated_at
    end
    
    panel "User Context" do
      attributes_table_for resource.user do
        row :email
        row :username
        row "Total Notifications" do |user|
          user.notifications.count
        end
        row "Unread Notifications" do |user|
          user.notifications.where(read_at: nil).count
        end
      end
    end
    
    if resource.notifiable_type == 'Story' && resource.notifiable
      panel "Related Story" do
        attributes_table_for resource.notifiable do
          row :title
          row :theme
          row :genre
          row :status
          row :creator do |story|
            link_to story.creator.email, admin_user_path(story.creator)
          end
        end
      end
    end
  end
  
  # Form configuration
  form do |f|
    f.inputs "Notification Details" do
      f.input :user, as: :select, collection: User.all.map { |u| ["#{u.email} (#{u.username})", u.id] }
      f.input :title
      f.input :message, as: :text
      f.input :notification_type
      f.input :notifiable_type
      f.input :notifiable_id
      f.input :read_at, as: :datetime_picker
    end
    f.actions
  end
  
  # Filters - avoid polymorphic association filters
  filter :user, as: :select, collection: -> { User.all.map { |u| [u.email, u.id] } }
  filter :title
  filter :notification_type
  filter :notifiable_type, as: :select, collection: ['Story', 'User', 'StoryContribution']
  filter :read_at
  filter :created_at
  
  # Scopes for different notification states
  scope :all, default: true
  scope :unread do |notifications|
    notifications.where(read_at: nil)
  end
  scope :read do |notifications|
    notifications.where.not(read_at: nil)
  end
  
end
