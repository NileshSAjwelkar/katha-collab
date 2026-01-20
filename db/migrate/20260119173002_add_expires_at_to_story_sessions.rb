class AddExpiresAtToStorySessions < ActiveRecord::Migration[8.1]
  def change
    add_column :story_sessions, :expires_at, :datetime
  end
end
