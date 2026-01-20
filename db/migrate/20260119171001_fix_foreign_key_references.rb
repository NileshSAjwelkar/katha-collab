class FixForeignKeyReferences < ActiveRecord::Migration[8.1]
  def up
    # Remove incorrect foreign keys
    remove_foreign_key :stories, :creators if foreign_key_exists?(:stories, :creators)
    remove_foreign_key :characters, :creators if foreign_key_exists?(:characters, :creators)
    remove_foreign_key :story_sessions, :current_turns if foreign_key_exists?(:story_sessions, :current_turns)
    
    # Add correct foreign keys
    add_foreign_key :stories, :users, column: :creator_id unless foreign_key_exists?(:stories, :users, column: :creator_id)
    add_foreign_key :characters, :users, column: :creator_id unless foreign_key_exists?(:characters, :users, column: :creator_id)
    add_foreign_key :story_sessions, :users, column: :current_turn_id unless foreign_key_exists?(:story_sessions, :users, column: :current_turn_id)
  end

  def down
    # Reverse the changes if needed
    remove_foreign_key :stories, :users, column: :creator_id if foreign_key_exists?(:stories, :users, column: :creator_id)
    remove_foreign_key :characters, :users, column: :creator_id if foreign_key_exists?(:characters, :users, column: :creator_id)
    remove_foreign_key :story_sessions, :users, column: :current_turn_id if foreign_key_exists?(:story_sessions, :users, column: :current_turn_id)
  end
end
