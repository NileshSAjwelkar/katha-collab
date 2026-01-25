class StoryContribution < ApplicationRecord
  belongs_to :story
  belongs_to :user

  validates :content, presence: true, length: {
    minimum: 10,
    maximum: 500,
    too_short: "must be at least 10 characters to move the story forward",
    too_long: "must be 500 characters or less to keep turns manageable"
  }
  validates :position, presence: true, uniqueness: { scope: :story_id }

  scope :ordered, -> { order(:position) }
  scope :recent, -> { order(created_at: :desc) }
  scope :by_user, ->(user) { where(user: user) }

  before_validation :set_position, on: :create

  def word_count
    content.split.length
  end

  def is_first?
    position == 1
  end

  def is_latest?
    position == story.story_contributions.maximum(:position)
  end

  def previous_contribution
    story.story_contributions.where("position < ?", position).order(:position).last
  end

  def next_contribution
    story.story_contributions.where("position > ?", position).order(:position).first
  end

  private

  def set_position
    return if position.present?
    self.position = (story.story_contributions.maximum(:position) || 0) + 1
  end

  # Ransack configuration for ActiveAdmin search functionality
  def self.ransackable_attributes(auth_object = nil)
    ["content", "created_at", "id", "id_value", "position", "updated_at", "word_count"]
  end

  def self.ransackable_associations(auth_object = nil)
    ["story", "user"]
  end
end
