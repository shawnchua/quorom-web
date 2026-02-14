class CreateMessages < ActiveRecord::Migration[8.1]
  def change
    create_table :messages do |t|
      t.text :content, null: false
      t.references :worker, null: false, foreign_key: true, index: true
      t.references :conversation, null: false, foreign_key: true, index: true
      t.references :organization, null: false, foreign_key: true, index: true

      t.timestamps
    end

    add_index :messages, [:conversation_id, :created_at]
    add_index :messages, [:organization_id, :created_at]
  end
end
