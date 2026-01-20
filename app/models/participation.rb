class Participation < ApplicationRecord
  belongs_to :story
  belongs_to :user

  enum :role, {
    participant: 0,
    moderator: 1
  }

  validates :user_id, uniqueness: { scope: :story_id, message: "is already participating in this story" }

  scope :active, -> { joins(:story).where(stories: { status: [:open_for_participants, :in_progress] }) }
  scope :by_role, ->(role) { where(role: role) }

  before_create :set_joined_at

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
end
