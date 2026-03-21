class StorySession < ApplicationRecord
  belongs_to :story
  belongs_to :current_turn, class_name: "User", optional: true
  belongs_to :ended_by, class_name: "User", optional: true

  enum :status, {
    waiting_to_start: 0,
    active: 1,
    paused: 2,
    completed: 3,
    expired: 4
  }

  validates :story_id, uniqueness: { 
    message: "already has an active session",
    conditions: -> { where(status: [:active, :paused]) }
  }

  scope :active_sessions, -> { where(status: :active) }
  scope :recently_completed, -> { where(status: :completed).order(ended_at: :desc) }

  before_create :set_started_at, if: -> { active? }
  before_update :set_ended_at, if: -> { completed? || expired? }

  def duration_elapsed
    return 0 unless started_at
    end_time = ended_at || Time.current
    ((end_time - started_at) / 1.minute).to_i
  end

  def time_remaining
    return 0 unless started_at && story.session_duration
    elapsed = duration_elapsed
    [ story.session_duration - elapsed, 0 ].max
  end

  def expired?
    return false unless started_at

    # Check if expires_at field is set and has passed
    if expires_at.present?
      return Time.current > expires_at
    end

    # Fall back to session_duration calculation
    story.session_duration_minutes && duration_elapsed >= story.session_duration_minutes
  end

  def can_continue?
    active? && !expired? && story.participants.any?
  end

  def next_participant
    participants = story.participants.order("participations.joined_at")
    return participants.first if current_turn.nil?

    current_index = participants.index(current_turn)
    return participants.first if current_index.nil?

    next_index = (current_index + 1) % participants.count
    participants[next_index]
  end

  def advance_turn!
    if can_continue?
      self.current_turn = next_participant
      save!
    end
  end

  def end_session!(ended_by: nil)
    return false unless active? || paused?

    self.status = :completed
    self.ended_at = Time.current
    self.ended_by = ended_by if ended_by
    save!

    # Update story status to completed
    story.update!(status: :completed)

    true
  end

  def pause_session!
    return false unless active?

    self.status = :paused
    self.paused_at = Time.current
    save!

    true
  end

  def resume_session!
    return false unless paused?

    self.status = :active
    self.paused_at = nil
    save!

    true
  end

  private

  def set_started_at
    self.started_at = Time.current
  end

  def set_ended_at
    self.ended_at = Time.current
  end
end
