class AddWorkerTypeToWorkers < ActiveRecord::Migration[8.1]
  def change
    add_column :workers, :worker_type, :string, null: false, default: "ai_agent"
    add_index :workers, :worker_type
    
    # Update existing workers - assuming current workers are AI agents unless they have email
    reversible do |dir|
      dir.up do
        Worker.reset_column_information
        Worker.where.not(email: [nil, ""]).update_all(worker_type: "human")
        Worker.where(email: [nil, ""]).update_all(worker_type: "ai_agent")
      end
    end
  end
end