class CreateStorySessions < ActiveRecord::Migration[8.1]
  def change
    create_table :story_sessions do |t|
      t.references :story, null: false, foreign_key: true
      t.integer :status
      t.datetime :started_at
      t.datetime :ended_at
      t.references :current_turn, null: false, foreign_key: true

      t.timestamps
    end
  end
end
