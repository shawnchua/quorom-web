class CreateConversationParticipants < ActiveRecord::Migration[8.1]
  def change
    create_table :conversation_participants do |t|
      t.references :conversation, null: false, foreign_key: true, index: true
      t.references :worker, null: false, foreign_key: true, index: true
      t.datetime :last_read_at

      t.timestamps
    end

    add_index :conversation_participants, [:conversation_id, :worker_id], unique: true, name: "index_conversation_participants_on_conv_and_worker"
  end
end
