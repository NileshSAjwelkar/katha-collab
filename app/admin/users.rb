ActiveAdmin.register User do
  
  # Permitted parameters - exclude sensitive fields
  permit_params :email, :username
  
  # Index page configuration
  index do
    selectable_column
    id_column
    column :email
    column :username
    column :created_at
    column "Created Stories" do |user|
      user.created_stories.count
    end
    column "Contributions" do |user|
      user.story_contributions.count
    end
    actions
  end
  
  # Show page configuration
  show do
    attributes_table do
      row :id
      row :email
      row :username
      row :created_at
      row :updated_at
    end
    
    panel "Created Stories (#{resource.created_stories.count})" do
      table_for resource.created_stories do
        column :title
        column :description do |story|
          truncate(story.description, length: 100)
        end
        column :created_at
        column "Contributors" do |story|
          story.story_contributions.count
        end
      end
    end
    
    panel "Participating Stories (#{resource.participating_stories.count})" do
      table_for resource.participating_stories do
        column :title
        column :theme
        column :status
        column :creator do |story|
          link_to story.creator.email, admin_user_path(story.creator)
        end
        column :created_at
      end
    end
    
    panel "Story Contributions (#{resource.story_contributions.count})" do
      table_for resource.story_contributions do
        column :story do |contribution|
          link_to contribution.story.title, admin_story_path(contribution.story)
        end
        column :content do |contribution|
          truncate(contribution.content, length: 100)
        end
        column :created_at
      end
    end
    
    panel "Notifications (#{resource.notifications.count})" do
      table_for resource.notifications do
        column :title
        column :message do |notification|
          truncate(notification.message, length: 100)
        end
        column :read_at
        column :created_at
      end
    end
  end
  
  # Form configuration
  form do |f|
    f.inputs "User Details" do
      f.input :email
      f.input :username
    end
    f.actions
  end
  
  # Filters
  filter :email
  filter :username
  filter :created_at
  
end
