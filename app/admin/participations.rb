ActiveAdmin.register Participation do
  
  # Permitted parameters
  permit_params :story_id, :user_id, :role, :joined_at
  
  # Index page configuration
  index do
    selectable_column
    id_column
    column :story do |participation|
      link_to truncate(participation.story.title, length: 30), admin_story_path(participation.story)
    end
    column :user do |participation|
      link_to participation.user.email, admin_user_path(participation.user)
    end
    column :role do |participation|
      status_tag participation.role.humanize, class: participation.role == 'moderator' ? 'important' : 'ok'
    end
    column :joined_at
    column "Is Creator?" do |participation|
      participation.is_creator? ? "Yes" : "No"
    end
    column :created_at
    actions
  end
  
  # Show page configuration
  show do
    attributes_table do
      row :id
      row :story do |participation|
        link_to participation.story.title, admin_story_path(participation.story)
      end
      row :user do |participation|
        link_to participation.user.email, admin_user_path(participation.user)
      end
      row :role do |participation|
        status_tag participation.role.humanize, class: participation.role == 'moderator' ? 'important' : 'ok'
      end
      row :joined_at
      row "Is Creator?" do |participation|
        participation.is_creator? ? "Yes" : "No"
      end
      row "Can Moderate?" do |participation|
        participation.can_moderate? ? "Yes" : "No"
      end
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
        row "Max Participants" do |story|
          story.max_participants
        end
        row "Current Participants" do |story|
          story.participations.count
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
        row "Total Participations" do |user|
          user.participations.count
        end
        row "Active Participations" do |user|
          user.participations.active.count
        end
        row "Moderator Roles" do |user|
          user.participations.by_role('moderator').count
        end
        row "Total Contributions" do |user|
          user.story_contributions.count
        end
      end
    end
  end
  
  # Form configuration
  form do |f|
    f.inputs "Participation Details" do
      f.input :story, as: :select, collection: Story.all.map { |s| [s.title, s.id] }
      f.input :user, as: :select, collection: User.all.map { |u| ["#{u.email} (#{u.username})", u.id] }
      f.input :role, as: :select, collection: Participation.roles.map { |key, value| [key.humanize, key] }
      f.input :joined_at, as: :datetime_picker
    end
    f.actions
  end
  
  # Filters
  filter :story, as: :select, collection: -> { Story.all.map { |s| [s.title, s.id] } }
  filter :user, as: :select, collection: -> { User.all.map { |u| [u.email, u.id] } }
  filter :role, as: :select, collection: Participation.roles.map { |key, value| [key.humanize, key] }
  filter :joined_at
  filter :created_at
  
  # Scopes for different participation types
  scope :all, default: true
  scope :participants do |participations|
    participations.by_role('participant')
  end
  scope :moderators do |participations|
    participations.by_role('moderator')
  end
  scope :active do |participations|
    participations.active
  end
  
end
