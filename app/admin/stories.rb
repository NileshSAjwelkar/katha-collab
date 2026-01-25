ActiveAdmin.register Story do
  # Permitted parameters for create and update
  permit_params :title, :theme, :genre, :description, :status, :max_participants, 
                :session_duration_minutes, :turn_time_limit_minutes, :opening_line, :creator_id

  # Index page configuration
  index do
    selectable_column
    id_column
    column :title
    column :creator do |story|
      link_to story.creator.username, admin_user_path(story.creator)
    end
    column :status do |story|
      status_tag story.status.humanize, class: story.status
    end
    column "Participants" do |story|
      "#{story.participants.count}/#{story.max_participants}"
    end
    column "Contributions" do |story|
      story.story_contributions.count
    end
    column :theme
    column :genre
    column :created_at
    actions
  end

  # Show page configuration
  show do
    attributes_table do
      row :id
      row :title
      row :creator do |story|
        link_to story.creator.username, admin_user_path(story.creator)
      end
      row :theme
      row :genre
      row :description
      row :opening_line
      row :status do |story|
        status_tag story.status.humanize, class: story.status
      end
      row :max_participants
      row :session_duration_minutes
      row :turn_time_limit_minutes
      row "Current Participants" do |story|
        story.participants.count
      end
      row "Total Contributions" do |story|
        story.story_contributions.count
      end
      row :created_at
      row :updated_at
    end

    panel "Story Session" do
      if story.story_session
        attributes_table_for story.story_session do
          row :status do |session|
            status_tag session.status.humanize, class: session.status
          end
          row :started_at
          row :expires_at
          row :ended_at
          row :current_turn do |session|
            if session.current_turn
              link_to session.current_turn.username, admin_user_path(session.current_turn)
            else
              "None"
            end
          end
        end
      else
        para "No session started yet."
      end
    end

    panel "Participants" do
      table_for story.participants do
        column :username do |user|
          link_to user.username, admin_user_path(user)
        end
        column :email
        column "Role" do |user|
          participation = story.participations.find_by(user: user)
          participation.role.humanize if participation
        end
        column "Joined At" do |user|
          participation = story.participations.find_by(user: user)
          participation.joined_at if participation
        end
        column "Contributions" do |user|
          story.story_contributions.where(user: user).count
        end
      end
    end

    panel "Recent Contributions (Chat)" do
      table_for story.story_contributions.includes(:user).limit(20) do
        column :user do |contribution|
          link_to contribution.user.username, admin_user_path(contribution.user)
        end
        column :content do |contribution|
          truncate(contribution.content, length: 150)
        end
        column :word_count
        column :created_at
        column :actions do |contribution|
          link_to "Delete", admin_story_contribution_path(contribution), 
                  method: :delete, confirm: "Are you sure?", class: "button"
        end
      end
    end
  end

  # Form configuration
  form do |f|
    f.inputs "Story Details" do
      f.input :creator, as: :select, collection: User.all.map { |u| [u.username, u.id] }
      f.input :title
      f.input :theme
      f.input :genre
      f.input :description, as: :text
      f.input :opening_line, as: :text
      f.input :status, as: :select, collection: Story.statuses.keys.map { |s| [s.humanize, s] }
      f.input :max_participants
      f.input :session_duration_minutes
      f.input :turn_time_limit_minutes
    end
    f.actions
  end

  # Filters
  filter :title
  filter :creator
  filter :status, as: :select, collection: Story.statuses.keys.map { |s| [s.humanize, s] }
  filter :theme
  filter :genre
  filter :max_participants
  filter :created_at

  # Scopes
  scope :all, default: true
  scope :open_for_participants
  scope :in_progress
  scope :completed

  # Actions
  action_item :manage_session, only: :show do
    if story.story_session&.active?
      link_to "End Session", end_session_admin_story_path(story), method: :patch, 
              confirm: "Are you sure you want to end this session?"
    elsif story.ready_to_start?
      link_to "Start Session", start_session_admin_story_path(story), method: :patch
    end
  end

  member_action :start_session, method: :patch do
    story = Story.find(params[:id])
    if story.ready_to_start?
      story.update!(status: :in_progress)
      story.create_story_session!(
        status: :active,
        started_at: Time.current,
        expires_at: story.session_duration_minutes.minutes.from_now,
        current_turn: story.participants.order("participations.joined_at").first
      )
      redirect_to admin_story_path(story), notice: "Session started successfully!"
    else
      redirect_to admin_story_path(story), alert: "Cannot start session - not enough participants."
    end
  end

  member_action :end_session, method: :patch do
    story = Story.find(params[:id])
    session = story.story_session
    if session&.active?
      session.update!(status: :ended, ended_at: Time.current)
      story.update!(status: :completed)
      redirect_to admin_story_path(story), notice: "Session ended successfully!"
    else
      redirect_to admin_story_path(story), alert: "No active session to end."
    end
  end
end
