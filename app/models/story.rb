class Story < ApplicationRecord
  belongs_to :creator, class_name: "User"
  has_many :participations, dependent: :destroy
  has_many :participants, through: :participations, source: :user
  has_many :story_contributions, dependent: :destroy
  has_many :characters, dependent: :destroy
  has_one :story_session, dependent: :destroy

  enum :status, {
    draft: 0,
    open_for_participants: 1,
    in_progress: 2,
    completed: 3,
    cancelled: 4
  }

  validates :title, presence: true, length: { minimum: 3, maximum: 100 }
  validates :description, length: { maximum: 500 }
  validates :max_participants, presence: true, numericality: {
    greater_than: 1,
    less_than_or_equal_to: 20
  }
  validates :session_duration_minutes, presence: true, numericality: {
    greater_than: 14,
    less_than_or_equal_to: 480 # 8 hours max
  }
  validates :turn_time_limit_minutes, presence: true, numericality: {
    greater_than: 0,
    less_than_or_equal_to: 15
  }

  scope :available_to_join, -> { where(status: :open_for_participants) }
  scope :recent, -> { order(created_at: :desc) }

  def can_join?(user)
    return false unless open_for_participants?
    return false if participants.include?(user)
    return false if participants.count >= max_participants
    true
  end

  def can_leave?(user)
    return false unless user
    return false if creator == user # Creator can't leave their own story
    return false unless participants.include?(user)
    return false if current_session&.active? # Can't leave once session starts
    return false unless open_for_participants? # Can only leave before session starts
    true
  end

  def user_participating?(user)
    return false unless user
    participants.include?(user) || creator == user
  end

  def ready_to_start?
    open_for_participants? && participants.count >= max_participants
  end

  def current_session
    story_session
  end

  def duration_in_hours
    session_duration_minutes / 60.0
  end

  def participants_count
    participants.count
  end

  def available_spots
    max_participants - participants_count
  end

  # Create or reactivate a story session
  def start_new_session!
    Rails.logger.info "=== STARTING NEW SESSION for Story #{id} ==="
    
    # If there's an existing session, handle it appropriately
    if story_session
      Rails.logger.info "Found existing session with status: #{story_session.status}"
      case story_session.status
      when 'active'
        Rails.logger.error "Cannot start: Session is already active"
        raise ActiveRecord::RecordInvalid.new(story_session), "Session is already active"
      when 'completed'
        Rails.logger.error "Cannot start: Story has already been completed"
        raise ActiveRecord::RecordInvalid.new(story_session), "Story has already been completed"
      when 'expired', 'paused'
        Rails.logger.info "Removing old #{story_session.status} session"
        # Remove old session and create new one
        story_session.destroy
      end
    else
      Rails.logger.info "No existing session found"
    end

    # Create new session
    Rails.logger.info "Creating new session..."
    new_session = create_story_session!(
      status: :active,
      started_at: Time.current,
      expires_at: session_duration_minutes.minutes.from_now,
      current_turn: participants.order("participations.joined_at").first
    )
    
    Rails.logger.info "=== SESSION CREATED SUCCESSFULLY: #{new_session.id} ==="
    new_session
  end

  # Ransack configuration for ActiveAdmin search functionality
  def self.ransackable_attributes(auth_object = nil)
    ["created_at", "description", "genre", "id", "id_value", "max_participants", 
     "opening_line", "session_duration_minutes", "status", "theme", "title", 
     "turn_time_limit_minutes", "updated_at"]
  end

  def self.ransackable_associations(auth_object = nil)
    ["creator", "participants", "participations", "story_contributions", "characters", "story_session"]
  end
end
