class CreateStoryContributions < ActiveRecord::Migration[8.1]
  def change
    create_table :story_contributions do |t|
      t.references :story, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.text :content
      t.integer :position

      t.timestamps
    end
  end
end
