class CreateActivities < ActiveRecord::Migration[8.1]
  def change
    create_table :activities do |t|
      t.references :organization, null: false, foreign_key: true
      t.references :worker, null: false, foreign_key: true
      t.string :action, null: false
      t.text :description
      t.references :task, null: true, foreign_key: true
      t.json :metadata, default: {}

      t.timestamps
    end

    add_index :activities, [:organization_id, :created_at]
    add_index :activities, :action
  end
end
