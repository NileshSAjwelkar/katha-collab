class CreateStories < ActiveRecord::Migration[8.1]
  def change
    create_table :stories do |t|
      t.string :title
      t.string :theme
      t.string :genre
      t.text :description
      t.integer :status
      t.integer :max_participants
      t.integer :session_duration
      t.references :creator, null: false, foreign_key: { to_table: :users }

      t.timestamps
    end
  end
end
