ActiveAdmin.register StoryContribution do
  
  # Permitted parameters
  permit_params :story_id, :user_id, :content, :position
  
  # Index page configuration
  index do
    selectable_column
    id_column
    column :story do |contribution|
      link_to truncate(contribution.story.title, length: 30), admin_story_path(contribution.story)
    end
    column :user do |contribution|
      link_to contribution.user.email, admin_user_path(contribution.user)
    end
    column :content do |contribution|
      truncate(contribution.content, length: 100)
    end
    column :position
    column :created_at
    actions
  end
  
  # Show page configuration
  show do
    attributes_table do
      row :id
      row :story do |contribution|
        link_to contribution.story.title, admin_story_path(contribution.story)
      end
      row :user do |contribution|
        link_to contribution.user.email, admin_user_path(contribution.user)
      end
      row :content
      row :position
      row :created_at
      row :updated_at
    end
    
    panel "Story Context" do
      attributes_table_for resource.story do
        row :title
        row :theme
        row :genre
        row :status
        row :creator do |story|
          link_to story.creator.email, admin_user_path(story.creator)
        end
        row "Total Contributions" do |story|
          story.story_contributions.count
        end
      end
    end
    
    panel "User Context" do
      attributes_table_for resource.user do
        row :email
        row :username
        row "Total Stories" do |user|
          user.stories.count
        end
        row "Total Contributions" do |user|
          user.story_contributions.count
        end
      end
    end
  end
  
  # Form configuration
  form do |f|
    f.inputs "Contribution Details" do
      f.input :story, as: :select, collection: Story.all.map { |s| [s.title, s.id] }
      f.input :user, as: :select, collection: User.all.map { |u| ["#{u.email} (#{u.username})", u.id] }
      f.input :content, as: :text
      f.input :position
    end
    f.actions
  end
  
  # Filters
  filter :story, as: :select, collection: -> { Story.all.map { |s| [s.title, s.id] } }
  filter :user, as: :select, collection: -> { User.all.map { |u| [u.email, u.id] } }
  filter :content
  filter :position
  filter :created_at
  
end
