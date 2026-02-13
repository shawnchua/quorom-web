class CreateSetupPackages < ActiveRecord::Migration[8.1]
  def change
    create_table :setup_packages do |t|
      t.references :organization, null: false, foreign_key: true
      t.string :name, null: false
      t.string :version, default: "1.0"
      t.text :description
      t.json :config_files, default: {}
      t.text :docker_compose_content
      t.text :env_template
      t.text :setup_script
      t.json :required_templates, default: []
      t.boolean :is_active, default: true
      t.integer :download_count, default: 0
      t.string :worker_registration_token

      t.timestamps
    end

    add_index :setup_packages, [:organization_id, :name], unique: true
    add_index :setup_packages, :is_active
    add_index :setup_packages, :worker_registration_token, unique: true
  end
end
