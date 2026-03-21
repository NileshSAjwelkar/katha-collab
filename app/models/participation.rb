class Participation < ApplicationRecord
  belongs_to :story
  belongs_to :user

  enum :role, {
    participant: 0,
    moderator: 1
  }

  validates :user_id, uniqueness: { scope: :story_id, message: "is already participating in this story" }

  scope :active, -> { joins(:story).where(stories: { status: [ :open_for_participants, :in_progress ] }) }
  scope :by_role, ->(role) { where(role: role) }

  before_create :set_joined_at
  after_create :notify_story_owner
  after_destroy :broadcast_leave_updates

  def is_creator?
    user == story.creator
  end

  def can_moderate?
    moderator? || is_creator?
  end

  private

  def set_joined_at
    self.joined_at = Time.current
  end

  def notify_story_owner
    # Don't notify or toast if the creator is joining their own story
    return if user == story.creator

    # Defensive: skip if essential data is missing
    return if user.username.blank? || story.title.blank?

    # Reload story to get accurate participant count
    story.reload

    # Double-check that we have valid data for the notification
    participant_count = story.participants.count
    return if participant_count.nil? || story.max_participants.nil?

    # Create notification for the story creator with accurate participant count
    story.creator.notifications.create!(
      message: "#{user.username.presence || 'A user'} has joined your story \"#{story.title}\"! #{participant_count}/#{story.max_participants} participants now.",
      notifiable: story,
      notification_type: "user_joined"
    )

    # Always send the join toast to the creator
    user_display_name = user.username.presence || 'A user'
    toast_message = ERB::Util.html_escape("#{user_display_name} joined the story \"#{story.title}\".")
    toast_title = ERB::Util.html_escape("New Member! 👋")
    toast_html = "<div data-toast-trigger data-toast-message=\"#{toast_message}\" data-toast-title=\"#{toast_title}\" data-toast-type=\"info\" data-toast-duration=\"4000\" style=\"display:none\"></div>"
    Turbo::StreamsChannel.broadcast_append_to(
      "user_#{story.creator.id}_notifications",
      target: "toast_container",
      html: toast_html
    )

    # If story now has all required participants, send the 'Ready to Start' toast
    if participant_count >= story.max_participants
      ready_message = "\"#{story.title}\" now has all #{story.max_participants} participants! Ready to start!"
      ready_title = "Ready to Start! 🚀"
      # Defensive: ensure message and title are not blank
      if ready_message.present? && ready_title.present?
        story.creator.notifications.create!(
          message: "Your story \"#{story.title}\" now has all #{story.max_participants} participants! You can begin the session when ready.",
          notifiable: story,
          notification_type: "ready_to_start"
        )
        ApplicationController.broadcast_toast_to_user(
          story.creator,
          ready_message,
          type: "turn",
          title: ready_title,
          duration: 8000
        )
      else
        Rails.logger.warn "[TOAST] Skipped sending 'Ready to Start' toast due to blank message or title: message='#{ready_message}', title='#{ready_title}'"
      end
    end

    # Broadcast real-time updates to the story page
    broadcast_story_updates
  end

  private

  def broadcast_story_updates
    # Broadcast user-specific updates to all potential viewers
    broadcast_to_story_viewers

    # Update the participants section (same for all users)
    participants_html = ApplicationController.render(
      partial: "stories/participants_section",
      locals: { story: story }
    )

    Turbo::StreamsChannel.broadcast_replace_to(
      "story_#{story.id}",
      target: "participants_section",
      html: participants_html
    )

    # Update the stats section (same for all users)
    stats_html = ApplicationController.render(
      partial: "stories/stats_section",
      locals: { story: story }
    )

    Turbo::StreamsChannel.broadcast_replace_to(
      "story_#{story.id}",
      target: "story_stats",
      html: stats_html
    )

    # Also broadcast story card update to stories index
    broadcast_story_index_update
  end

  def broadcast_leave_updates
    # Broadcast real-time updates when a participant leaves
    # Note: We need to reload the story to get updated participant count
    story.reload

    # Send toast notification to story viewers
    broadcast_leave_notification_to_story_viewers(user)

    # Broadcast user-specific updates to all potential viewers
    broadcast_to_story_viewers

    # Update the participants section (same for all users)
    participants_html = ApplicationController.render(
      partial: "stories/participants_section",
      locals: { story: story }
    )

    Turbo::StreamsChannel.broadcast_replace_to(
      "story_#{story.id}",
      target: "participants_section",
      html: participants_html
    )

    # Update the stats section (same for all users)
    stats_html = ApplicationController.render(
      partial: "stories/stats_section",
      locals: { story: story }
    )

    Turbo::StreamsChannel.broadcast_replace_to(
      "story_#{story.id}",
      target: "story_stats",
      html: stats_html
    )

    # Also broadcast story card update to stories index
    broadcast_story_index_update
  end

  def broadcast_to_story_viewers
    # Reload story to get updated participant count for ready_to_start? check
    story.reload

    # Get all users who might be viewing this story
    potential_viewers = [ story.creator ] + story.participants

    potential_viewers.uniq.each do |viewer|
      # Generate action buttons specific to each viewer
      actions_html = ApplicationController.render(
        partial: "stories/action_buttons",
        locals: { story: story, current_user: viewer }
      )

      # Broadcast to user-specific channel
      Turbo::StreamsChannel.broadcast_replace_to(
        "story_#{story.id}_user_#{viewer.id}",
        target: "story_actions",
        html: actions_html
      )
    end
  end

  def broadcast_join_notification_to_story_viewers
    # Broadcast a toast to all viewers of the story (creator + all participants)
    viewers = [story.creator] + story.participants.to_a
    viewers.uniq.each do |viewer|
      # Don't show the join toast to the user who just joined (they get their own toast already)
      next if viewer == user
      # Only send to creator if they are not the joining user
      if viewer == story.creator && user == story.creator
        next
      end
      # Defensive: skip if username or title is blank
      next if user.username.blank? || story.title.blank?
      toast_message = ERB::Util.html_escape("#{user.username} joined the story \"#{story.title}\".")
      toast_title = ERB::Util.html_escape("New Member! 👋")
      toast_html = "<div data-toast-trigger data-toast-message=\"#{toast_message}\" data-toast-title=\"#{toast_title}\" data-toast-type=\"info\" data-toast-duration=\"4000\" style=\"display:none\"></div>"
      Turbo::StreamsChannel.broadcast_append_to(
        "user_#{viewer.id}_notifications",
        target: "toast_container",
        html: toast_html
      )
    end
  end

  def broadcast_leave_notification_to_story_viewers(leaving_user)
    # Broadcast a toast to all viewers of the story (creator + all participants)
    viewers = [story.creator] + story.participants.to_a
    viewers.uniq.each do |viewer|
      # Don't show the leave toast to the user who just left
      next if viewer == leaving_user
      user_display_name = leaving_user.full_name.presence || leaving_user.username.presence || "A user"
      toast_message = ERB::Util.html_escape("#{user_display_name} left the story \"#{story.title}\".")
      toast_title = ERB::Util.html_escape("Member Left 👋")
      toast_html = "<div data-toast-trigger data-toast-message=\"#{toast_message}\" data-toast-title=\"#{toast_title}\" data-toast-type=\"warning\" data-toast-duration=\"4000\" style=\"display:none\"></div>"
      Turbo::StreamsChannel.broadcast_append_to(
        "user_#{viewer.id}_notifications",
        target: "toast_container",
        html: toast_html
      )
    end
  end

  def broadcast_story_index_update
    # Update the story card on the stories index page
    story_card_html = ApplicationController.render(
      partial: "stories/story_card_broadcast",
      locals: { story: story }
    )

    Turbo::StreamsChannel.broadcast_replace_to(
      "stories_index",
      target: "story_card_#{story.id}",
      html: story_card_html
    )
  end

  # Ransack configuration for search functionality
  def self.ransackable_attributes(auth_object = nil)
    %w[role joined_at created_at updated_at]
  end

  def self.ransackable_associations(auth_object = nil)
    %w[story user]
  end
end
