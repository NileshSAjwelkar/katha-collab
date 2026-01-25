class Character < ApplicationRecord
  belongs_to :story
  belongs_to :creator, class_name: "User"

  validates :name, presence: true, length: { minimum: 2, maximum: 50 }
  validates :name, uniqueness: { scope: :story_id, message: "already exists in this story" }
  validates :description, length: { maximum: 300 }

  scope :by_story, ->(story) { where(story: story) }
  scope :created_by, ->(user) { where(creator: user) }

  def created_by?(user)
    creator == user
  end

  def can_be_edited_by?(user)
    created_by?(user) || story.creator == user
  end

  # Ransack configuration for search functionality
  def self.ransackable_attributes(auth_object = nil)
    %w[name description created_at updated_at]
  end

  def self.ransackable_associations(auth_object = nil)
    %w[story creator]
  end
end
