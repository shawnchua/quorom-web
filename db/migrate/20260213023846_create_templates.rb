class CreateTemplates < ActiveRecord::Migration[8.1]
  def change
    create_table :templates do |t|
      t.references :organization, null: true, foreign_key: true
      t.string :name, null: false
      t.text :description
      t.string :template_type, null: false
      t.string :category, default: "general"
      t.json :content, default: {}
      t.string :version, default: "1.0"
      t.boolean :is_public, default: false
      t.integer :usage_count, default: 0
      t.references :parent_template, null: true, foreign_key: { to_table: :templates }

      t.timestamps
    end

    add_index :templates, :template_type
    add_index :templates, :category
    add_index :templates, :is_public
    add_index :templates, [:organization_id, :name]
  end
end
