class CreateCharacters < ActiveRecord::Migration[8.1]
  def change
    create_table :characters do |t|
      t.references :story, null: false, foreign_key: true
      t.string :name
      t.text :description
      t.references :creator, null: false, foreign_key: true

      t.timestamps
    end
  end
end
