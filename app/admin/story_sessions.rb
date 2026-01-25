ActiveAdmin.register StorySession do
  # Permitted parameters for create and update
  permit_params :story_id, :status, :started_at, :ended_at, :current_turn_id, :expires_at, :ended_by_id

  # Index page configuration
  index do
    selectable_column
    id_column
    column :story do |session|
      link_to session.story.title, admin_story_path(session.story)
    end
    column :status do |session|
      status_tag session.status.humanize, class: session.status
    end
    column :current_turn do |session|
      if session.current_turn
        link_to session.current_turn.username, admin_user_path(session.current_turn)
      else
        "None"
      end
    end
    column :started_at
    column :expires_at
    column :ended_at
    column "Duration" do |session|
      if session.ended_at && session.started_at
        distance_of_time_in_words(session.started_at, session.ended_at)
      elsif session.started_at
        "#{distance_of_time_in_words(session.started_at, Time.current)} (ongoing)"
      else
        "Not started"
      end
    end
    actions
  end

  # Show page configuration
  show do
    attributes_table do
      row :id
      row :story do |session|
        link_to session.story.title, admin_story_path(session.story)
      end
      row :status do |session|
        status_tag session.status.humanize, class: session.status
      end
      row :current_turn do |session|
        if session.current_turn
          link_to session.current_turn.username, admin_user_path(session.current_turn)
        else
          "None"
        end
      end
      row :started_at
      row :expires_at
      row :ended_at
      row :ended_by do |session|
        if session.ended_by
          link_to session.ended_by.username, admin_user_path(session.ended_by)
        else
          "Not ended yet"
        end
      end
      row "Total Duration" do |session|
        if session.ended_at && session.started_at
          distance_of_time_in_words(session.started_at, session.ended_at)
        elsif session.started_at
          "#{distance_of_time_in_words(session.started_at, Time.current)} (ongoing)"
        else
          "Not started"
        end
      end
      row :created_at
      row :updated_at
    end

    panel "Session Timeline" do
      timeline_data = []
      
      if story_session.started_at
        timeline_data << {
          event: "Session Started",
          time: story_session.started_at,
          user: story_session.story.creator
        }
      end

      story_session.story.story_contributions.includes(:user).each do |contribution|
        timeline_data << {
          event: "Contribution Added",
          time: contribution.created_at,
          user: contribution.user,
          content: truncate(contribution.content, length: 50)
        }
      end

      if story_session.ended_at
        timeline_data << {
          event: "Session Ended",
          time: story_session.ended_at,
          user: story_session.ended_by
        }
      end

      timeline_data.sort_by { |item| item[:time] }

      table_for timeline_data do
        column "Event", :event
        column "Time", :time
        column "User" do |item|
          link_to item[:user].username, admin_user_path(item[:user]) if item[:user]
        end
        column "Details", :content
      end
    end
  end

  # Form configuration
  form do |f|
    f.inputs "Session Details" do
      f.input :story, as: :select, collection: Story.all.map { |s| ["#{s.title} (#{s.creator.username})", s.id] }
      f.input :status, as: :select, collection: StorySession.statuses.keys.map { |s| [s.humanize, s] }
      f.input :current_turn, as: :select, collection: User.all.map { |u| [u.username, u.id] }, include_blank: "None"
      f.input :started_at, as: :datetime_picker
      f.input :expires_at, as: :datetime_picker
      f.input :ended_at, as: :datetime_picker
      f.input :ended_by, as: :select, collection: User.all.map { |u| [u.username, u.id] }, include_blank: "None"
    end
    f.actions
  end

  # Filters
  filter :story, as: :select, collection: -> { Story.all.map { |s| [s.title, s.id] } }
  filter :status, as: :select, collection: StorySession.statuses.keys.map { |s| [s.humanize, s] }
  filter :current_turn, as: :select, collection: -> { User.all.map { |u| [u.username, u.id] } }
  filter :started_at
  filter :expires_at
  filter :ended_at

  # Scopes
  scope :all, default: true
  scope :active do |sessions|
    sessions.where(status: :active)
  end
  scope :ended do |sessions|
    sessions.where(status: :ended)
  end
  scope :expired do |sessions|
    sessions.where(status: :expired)
  end

  # Actions
  action_item :end_session, only: :show do
    if story_session.status == "active"
      link_to "End Session", end_session_admin_story_session_path(story_session), 
              method: :patch, confirm: "Are you sure you want to end this session?"
    end
  end

  member_action :end_session, method: :patch do
    session = StorySession.find(params[:id])
    if session.active?
      session.update!(status: :ended, ended_at: Time.current)
      session.story.update!(status: :completed)
      redirect_to admin_story_session_path(session), notice: "Session ended successfully!"
    else
      redirect_to admin_story_session_path(session), alert: "Session is not active."
    end
  end
end
