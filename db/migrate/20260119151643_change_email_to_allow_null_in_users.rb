class ChangeEmailToAllowNullInUsers < ActiveRecord::Migration[8.1]
  def change
    # Since we want both email and username to be required,
    # we need to ensure existing users have valid emails
    # This migration will clean up any existing data issues
    
    # First, delete any users with empty emails or usernames since we're making both required
    execute "DELETE FROM users WHERE email = '' OR username = '' OR email IS NULL OR username IS NULL"
    
    # Ensure email is not null and has a default empty string
    change_column :users, :email, :string, null: false, default: ""
    change_column :users, :username, :string, null: false, default: ""
  end
end
