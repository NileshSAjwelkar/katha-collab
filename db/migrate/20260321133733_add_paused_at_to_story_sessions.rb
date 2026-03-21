class AddPausedAtToStorySessions < ActiveRecord::Migration[8.1]
  def change
    add_column :story_sessions, :paused_at, :datetime
  end
end
