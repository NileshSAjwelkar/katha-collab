ActiveAdmin.register Participation do
  # Permitted parameters for create and update
  permit_params :story_id, :user_id, :role, :joined_at

  # Index page configuration
  index do
    selectable_column
    id_column
    column :story do |participation|
      link_to participation.story.title, admin_story_path(participation.story)
    end
    column :user do |participation|
      link_to participation.user.username, admin_user_path(participation.user)
    end
    column :role do |participation|
      status_tag participation.role.humanize, class: participation.role
    end
    column :joined_at
    column "Contributions" do |participation|
      participation.story.story_contributions.where(user: participation.user).count
    end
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
        link_to participation.user.username, admin_user_path(participation.user)
      end
      row :role do |participation|
        status_tag participation.role.humanize, class: participation.role
      end
      row :joined_at
      row :created_at
      row :updated_at
    end

    panel "User's Contributions to this Story" do
      table_for participation.story.story_contributions.where(user: participation.user).includes(:user) do
        column :content do |contribution|
          truncate(contribution.content, length: 150)
        end
        column :word_count
        column :created_at
        column :actions do |contribution|
          link_to "View", admin_story_contribution_path(contribution), class: "button"
        end
      end
    end
  end

  # Form configuration
  form do |f|
    f.inputs "Participation Details" do
      f.input :story, as: :select, collection: Story.all.map { |s| ["#{s.title} (#{s.creator.username})", s.id] }
      f.input :user, as: :select, collection: User.all.map { |u| [u.username, u.id] }
      f.input :role, as: :select, collection: Participation.roles.keys.map { |r| [r.humanize, r] }
      f.input :joined_at, as: :datetime_picker
    end
    f.actions
  end

  # Filters
  filter :story, as: :select, collection: -> { Story.all.map { |s| [s.title, s.id] } }
  filter :user, as: :select, collection: -> { User.all.map { |u| [u.username, u.id] } }
  filter :role, as: :select, collection: Participation.roles.keys.map { |r| [r.humanize, r] }
  filter :joined_at

  # Scopes
  scope :all, default: true
  scope :participants do |participations|
    participations.where(role: :participant)
  end
  scope :moderators do |participations|
    participations.where(role: :moderator)
  end
  scope "Recent (24h)", :recent do |participations|
    participations.where("joined_at >= ?", 24.hours.ago)
  end
end
