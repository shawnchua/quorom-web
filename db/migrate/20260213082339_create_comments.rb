class CreateComments < ActiveRecord::Migration[8.1]
  def change
    create_table :comments do |t|
      t.text :content, null: false
      t.references :worker, null: false, foreign_key: true, index: true
      t.references :task, null: false, foreign_key: true, index: true
      t.references :organization, null: false, foreign_key: true, index: true

      t.timestamps
    end

    add_index :comments, [:task_id, :created_at]
    add_index :comments, [:organization_id, :created_at]
  end
end
