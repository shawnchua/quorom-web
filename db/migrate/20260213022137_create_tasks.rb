class CreateTasks < ActiveRecord::Migration[8.1]
  def change
    create_table :tasks do |t|
      t.string :title, null: false
      t.text :description
      t.references :organization, null: false, foreign_key: true
      t.references :creator_worker, null: true, foreign_key: { to_table: :workers }
      t.references :assignee_worker, null: true, foreign_key: { to_table: :workers }
      t.string :status, default: "pending"
      t.string :priority, default: "medium"
      t.datetime :due_date
      t.datetime :started_at
      t.datetime :completed_at
      t.string :recurrence_rule
      t.json :metadata, default: {}

      t.timestamps
    end

    add_index :tasks, [:organization_id, :status]
    add_index :tasks, [:organization_id, :priority]
    add_index :tasks, :due_date
  end
end
