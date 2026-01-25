class AdminUser < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, 
         :recoverable, :rememberable, :validatable

  # Allow login method for compatibility with Devise configuration
  def login
    email
  end

  # Override Devise's find_for_database_authentication to use email only
  def self.find_for_database_authentication(warden_conditions)
    conditions = warden_conditions.dup
    if (login = conditions.delete(:login))
      where(conditions.to_h).where(email: login).first
    else
      where(conditions.to_h).first
    end
  end
end
