ActiveAdmin.register Story do
  
  # Permitted parameters
  permit_params :title, :theme, :genre, :description, :status, :max_participants, 
                :session_duration_minutes, :turn_time_limit_minutes, :opening_line
  
  # Index page configuration
  index do
    selectable_column
    id_column
    column :title
    column :theme
    column :genre
    column :status
    column :creator, sortable: 'creator.email'
    column :max_participants
    column "Participants" do |story|
      story.story_contributions.distinct.count(:user_id)
    end
    column "Contributions" do |story|
      story.story_contributions.count
    end
    column :created_at
    actions
  end
  
  # Show page configuration
  show do
    attributes_table do
      row :id
      row :title
      row :theme
      row :genre
      row :description
      row :status
      row :creator
      row :max_participants
      row :session_duration_minutes
      row :turn_time_limit_minutes
      row :opening_line
      row :created_at
      row :updated_at
    end
    
    panel "Participants (#{resource.participations.count})" do
      table_for resource.participations.includes(:user) do
        column "User" do |participation|
          link_to participation.user.email, admin_user_path(participation.user)
        end
        column "Username" do |participation|
          participation.user.username
        end
        column "Role" do |participation|
          status_tag participation.role.humanize, class: participation.role == 'moderator' ? 'important' : 'ok'
        end
        column "Joined At" do |participation|
          participation.joined_at&.strftime("%B %d, %Y at %I:%M %p")
        end
        column "Contributions" do |participation|
          resource.story_contributions.where(user: participation.user).count
        end
      end
    end
    
    panel "Story Contributions (#{resource.story_contributions.count})" do
      table_for resource.story_contributions.includes(:user).order(:created_at) do
        column :user do |contribution|
          link_to contribution.user.email, admin_user_path(contribution.user)
        end
        column :content do |contribution|
          truncate(contribution.content, length: 150)
        end
        column :created_at
      end
    end
    
    panel "Characters (#{resource.characters.count})" do
      table_for resource.characters do
        column :name
        column :description do |character|
          truncate(character.description, length: 100)
        end
        column :created_at
      end
    end
  end
  
  # Form configuration
  form do |f|
    f.inputs "Story Details" do
      f.input :title
      f.input :theme
      f.input :genre
      f.input :description, as: :text
      f.input :status, as: :select, collection: Story.statuses.map { |key, value| [key.humanize, key] }
      f.input :max_participants
      f.input :session_duration_minutes
      f.input :turn_time_limit_minutes
      f.input :opening_line, as: :text
    end
    f.actions
  end
  
  # Filters
  filter :title
  filter :theme
  filter :genre
  filter :status, as: :select, collection: Story.statuses.map { |key, value| [key.humanize, key] }
  filter :creator, as: :select, collection: -> { User.all.map { |u| [u.email, u.id] } }
  filter :created_at
  
end
