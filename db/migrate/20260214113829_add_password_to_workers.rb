class AddPasswordToWorkers < ActiveRecord::Migration[8.1]
  def change
    add_column :workers, :encrypted_password, :string, default: "", null: false
    add_column :workers, :email, :string
    
    add_index :workers, :email
  end
end