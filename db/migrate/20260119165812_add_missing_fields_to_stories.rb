class AddMissingFieldsToStories < ActiveRecord::Migration[8.1]
  def change
    add_column :stories, :session_duration_minutes, :integer
    add_column :stories, :turn_time_limit_minutes, :integer
    add_column :stories, :opening_line, :text
  end
end
