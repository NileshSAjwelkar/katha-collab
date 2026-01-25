class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable

  # Custom validations - both email and username are required
  validates :email, presence: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :email, uniqueness: { case_sensitive: false }
  validates :password, length: { minimum: 6 }, if: :password_required?

  # Validations for username
  validates :username, presence: true, uniqueness: { case_sensitive: false }
  validates :username, format: { with: /\A[a-zA-Z0-9_]+\z/, message: "can only contain letters, numbers, and underscores" }
  validates :username, length: { minimum: 3, maximum: 30 }

  # Allow login with username or email
  attr_writer :login

  def login
    @login || username || email
  end

  def email_required?
    true
  end

  def password_required?
    new_record? || password.present? || password_confirmation.present?
  end

  def name
    username
  end

  def full_name
    username || email.split("@").first
  end

  # Story-related associations
  has_many :created_stories, class_name: "Story", foreign_key: "creator_id", dependent: :destroy
  has_many :participations, dependent: :destroy
  has_many :participating_stories, through: :participations, source: :story
  has_many :story_contributions, dependent: :destroy
  has_many :created_characters, class_name: "Character", foreign_key: "creator_id", dependent: :destroy
  has_many :current_turn_sessions, class_name: "StorySession", foreign_key: "current_turn_id"
  has_many :notifications, dependent: :destroy

  def self.find_for_database_authentication(warden_conditions)
    conditions = warden_conditions.dup
    if (login = conditions.delete(:login))
      where(conditions.to_h).where([ "lower(username) = :value OR lower(email) = :value", { value: login.downcase } ]).first
    elsif conditions.has_key?(:username) || conditions.has_key?(:email)
      where(conditions.to_h).first
    end
  end

  # Story-related methods
  def active_stories
    participating_stories.where(status: [ :open_for_participants, :in_progress ])
  end

  def completed_stories
    participating_stories.where(status: :completed)
  end

  def total_contributions
    story_contributions.count
  end

  def total_words_contributed
    story_contributions.sum { |contribution| contribution.word_count }
  end

  def is_participating_in?(story)
    participating_stories.include?(story)
  end

  def can_contribute_to?(story)
    return false unless is_participating_in?(story)
    return false unless story.in_progress?
    return false unless story.story_session&.active?

    story.story_session.current_turn == self
  end

  def can_moderate?(story)
    return false unless story
    return true if story.creator == self

    participation = participations.find_by(story: story)
    participation&.can_moderate?
  end

  # Ransack configuration for ActiveAdmin search functionality
  def self.ransackable_attributes(auth_object = nil)
    ["created_at", "email", "id", "id_value", "updated_at", "username"]
  end

  def self.ransackable_associations(auth_object = nil)
    ["created_stories", "participations", "participating_stories", "story_contributions", "notifications"]
  end
end
