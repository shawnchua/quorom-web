class CreateConversations < ActiveRecord::Migration[8.1]
  def change
    create_table :conversations do |t|
      t.references :organization, null: false, foreign_key: true, index: true

      t.timestamps
    end

    add_index :conversations, [:organization_id, :updated_at]
  end
end
