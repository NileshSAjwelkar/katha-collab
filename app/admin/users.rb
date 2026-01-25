ActiveAdmin.register User do
  # Permitted parameters for create and update
  permit_params :email, :username, :password, :password_confirmation

  # Index page configuration
  index do
    selectable_column
    id_column
    column :username
    column :email
    column "Stories Created", :created_stories_count do |user|
      user.created_stories.count
    end
    column "Stories Participated", :participating_stories_count do |user|
      user.participating_stories.count
    end
    column "Total Contributions" do |user|
      user.total_contributions
    end
    column :created_at
    column :last_sign_in_at
    actions
  end

  # Show page configuration
  show do
    attributes_table do
      row :id
      row :username
      row :email
      row :created_at
      row :updated_at
      row :last_sign_in_at
      row :sign_in_count
      row "Stories Created" do |user|
        user.created_stories.count
      end
      row "Stories Participated" do |user|
        user.participating_stories.count
      end
      row "Total Contributions" do |user|
        user.total_contributions
      end
    end

    panel "Created Stories" do
      table_for user.created_stories.includes(:participants).limit(10) do
        column :title do |story|
          link_to story.title, admin_story_path(story)
        end
        column :status
        column "Participants" do |story|
          story.participants.count
        end
        column :created_at
      end
    end

    panel "Recent Contributions" do
      table_for user.story_contributions.includes(:story).limit(10) do
        column "Story" do |contribution|
          link_to contribution.story.title, admin_story_path(contribution.story)
        end
        column :content do |contribution|
          truncate(contribution.content, length: 100)
        end
        column :created_at
      end
    end
  end

  # Form configuration
  form do |f|
    f.inputs "User Details" do
      f.input :username
      f.input :email
      f.input :password
      f.input :password_confirmation
    end
    f.actions
  end

  # Filters
  filter :username
  filter :email
  filter :created_at
  filter :last_sign_in_at
end
