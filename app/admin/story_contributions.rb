ActiveAdmin.register StoryContribution do
  # Permitted parameters for create and update
  permit_params :content, :user_id, :story_id, :position

  # Index page configuration
  index do
    selectable_column
    id_column
    column :story do |contribution|
      link_to contribution.story.title, admin_story_path(contribution.story)
    end
    column :user do |contribution|
      link_to contribution.user.username, admin_user_path(contribution.user)
    end
    column :content do |contribution|
      truncate(contribution.content, length: 100)
    end
    column :word_count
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
        link_to contribution.user.username, admin_user_path(contribution.user)
      end
      row :content do |contribution|
        simple_format(contribution.content)
      end
      row :word_count
      row :position
      row :created_at
      row :updated_at
    end

    panel "Story Context" do
      attributes_table_for story_contribution.story do
        row :title
        row :status
        row "Total Contributions" do |story|
          story.story_contributions.count
        end
        row "This contribution is #" do
          story_contribution.story.story_contributions.where("created_at <= ?", story_contribution.created_at).count
        end
      end
    end
  end

  # Form configuration
  form do |f|
    f.inputs "Contribution Details" do
      f.input :story, as: :select, collection: Story.all.map { |s| ["#{s.title} (#{s.creator.username})", s.id] }
      f.input :user, as: :select, collection: User.all.map { |u| [u.username, u.id] }
      f.input :content, as: :text, rows: 6
      f.input :position
    end
    f.actions
  end

  # Filters
  filter :story, as: :select, collection: -> { Story.all.map { |s| [s.title, s.id] } }
  filter :user, as: :select, collection: -> { User.all.map { |u| [u.username, u.id] } }
  filter :content
  filter :word_count
  filter :created_at

  # Scopes
  scope :all, default: true
  scope "Recent (24h)", :recent do |contributions|
    contributions.where("created_at >= ?", 24.hours.ago)
  end
  scope "Long contributions (50+ words)", :long do |contributions|
    contributions.where("word_count >= ?", 50)
  end

  # Batch actions
  batch_action :destroy, confirm: "Are you sure you want to delete these contributions?" do |ids|
    StoryContribution.find(ids).each(&:destroy)
    redirect_to collection_path, notice: "Contributions deleted successfully!"
  end
end
