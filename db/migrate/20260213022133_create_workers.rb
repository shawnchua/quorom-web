class CreateWorkers < ActiveRecord::Migration[8.1]
  def change
    create_table :workers do |t|
      t.string :name
      t.text :description
      t.references :organization, null: false, foreign_key: true
      t.string :role
      t.string :status
      t.string :api_key_hash
      t.datetime :api_key_last_rotated_at
      t.json :configuration
      t.string :capabilities

      t.timestamps
    end
  end
end
