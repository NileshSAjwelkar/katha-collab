ActiveAdmin.register Character do
  
  # Permitted parameters
  permit_params :story_id, :name, :description, :creator_id
  
  # Index page configuration
  index do
    selectable_column
    id_column
    column :name
    column :story do |character|
      link_to truncate(character.story.title, length: 30), admin_story_path(character.story)
    end
    column :creator do |character|
      link_to character.creator.email, admin_user_path(character.creator)
    end
    column :description do |character|
      truncate(character.description, length: 80)
    end
    column :created_at
    actions
  end
  
  # Show page configuration
  show do
    attributes_table do
      row :id
      row :name
      row :story do |character|
        link_to character.story.title, admin_story_path(character.story)
      end
      row :creator do |character|
        link_to character.creator.email, admin_user_path(character.creator)
      end
      row :description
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
        row "Total Characters" do |story|
          story.characters.count
        end
        row "Total Contributions" do |story|
          story.story_contributions.count
        end
      end
    end
    
    panel "Creator Context" do
      attributes_table_for resource.creator do
        row :email
        row :username
        row "Total Characters Created" do |user|
          user.characters.count
        end
        row "Total Stories" do |user|
          user.stories.count
        end
      end
    end
  end
  
  # Form configuration
  form do |f|
    f.inputs "Character Details" do
      f.input :story, as: :select, collection: Story.all.map { |s| [s.title, s.id] }
      f.input :creator, as: :select, collection: User.all.map { |u| ["#{u.email} (#{u.username})", u.id] }
      f.input :name
      f.input :description, as: :text
    end
    f.actions
  end
  
  # Filters
  filter :name
  filter :story, as: :select, collection: -> { Story.all.map { |s| [s.title, s.id] } }
  filter :creator, as: :select, collection: -> { User.all.map { |u| [u.email, u.id] } }
  filter :description
  filter :created_at
  
end
