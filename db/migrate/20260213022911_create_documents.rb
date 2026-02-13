class CreateDocuments < ActiveRecord::Migration[8.1]
  def change
    create_table :documents do |t|
      t.references :organization, null: false, foreign_key: true
      t.references :worker, null: false, foreign_key: true
      t.string :title, null: false
      t.string :slug, null: false
      t.string :document_type, null: false, default: "note"
      t.references :parent, null: true, foreign_key: { to_table: :documents }
      t.string :file_path
      t.text :content
      t.json :metadata, default: {}

      t.timestamps
    end

    add_index :documents, [:organization_id, :slug], unique: true
    add_index :documents, [:organization_id, :document_type]
  end
end
