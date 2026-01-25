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
    # Don't notify if the creator is joining their own story
    return if user == story.creator

    # Create notification for the story creator
    story.creator.notifications.create!(
      message: "#{user.username} has joined your story \"#{story.title}\"! #{story.participants_count}/#{story.max_participants} participants now.",
      notifiable: story,
      notification_type: "user_joined"
    )

    # Send real-time toast notification to story creator
    ApplicationController.broadcast_toast_to_user(
      story.creator,
      "#{user.username} joined \"#{story.title}\". #{story.participants_count}/#{story.max_participants} participants.",
      type: "success",
      title: "New Participant! 👥",
      duration: 6000
    )

    # Send toast notifications to all existing participants (excluding the new joiner and creator)
    existing_participants = story.participants.where.not(id: [user.id, story.creator.id])
    existing_participants.each do |participant|
      ApplicationController.broadcast_toast_to_user(
        participant,
        "#{user.username} joined the story \"#{story.title}\".",
        type: "info",
        title: "New Member! 👋",
        duration: 4000
      )
    end

    # Send toast notification to all story viewers (people currently on the story page)
    broadcast_join_notification_to_story_viewers

    # Broadcast real-time updates to the story page
    broadcast_story_updates

    # If story is now ready to start, send additional notification
    if story.ready_to_start? && story.participants_count == 2
      story.creator.notifications.create!(
        message: "Your story \"#{story.title}\" now has enough participants to start! You can begin the session when ready.",
        notifiable: story,
        notification_type: "ready_to_start"
      )

      ApplicationController.broadcast_toast_to_user(
        story.creator,
        "\"#{story.title}\" now has enough participants to start!",
        type: "turn",
        title: "Ready to Start! 🚀",
        duration: 8000
      )
    end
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
    # Send toast notification to everyone currently viewing the story page
    # This uses the story-specific channel that viewers subscribe to when on the story show page
    toast_html = ApplicationController.render(
      partial: "shared/toast",
      locals: {
        toast_id: SecureRandom.hex(8),
        message: "#{user.username} joined the story! #{story.participants_count}/#{story.max_participants} participants now.",
        title: "Story Updated! ✨",
        type: "info",
        duration: 4000
      }
    )

    # Broadcast to the general story channel (viewers of story page will see this)
    Turbo::StreamsChannel.broadcast_append_to(
      "story_#{story.id}",
      target: "toast_container",
      html: toast_html
    )
  end

  def broadcast_leave_notification_to_story_viewers(leaving_user)
    # Send toast notification to everyone currently viewing the story page
    toast_html = ApplicationController.render(
      partial: "shared/toast",
      locals: {
        toast_id: SecureRandom.hex(8),
        message: "#{leaving_user.full_name} left the story. #{story.participants_count}/#{story.max_participants} participants now.",
        title: "Story Updated! 👋",
        type: "info",
        duration: 4000
      }
    )

    # Broadcast to the general story channel
    Turbo::StreamsChannel.broadcast_append_to(
      "story_#{story.id}",
      target: "toast_container",
      html: toast_html
    )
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
