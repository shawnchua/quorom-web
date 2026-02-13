class CreateUsers < ActiveRecord::Migration[8.1]
  def change
    create_table :users do |t|
      t.string :email, null: false, default: ""
      t.references :organization, null: false, foreign_key: true
      t.string :auth_provider, default: "devise"
      t.string :auth0_uid
      t.string :encrypted_password, null: false, default: ""
      t.string :role, default: "org_admin"

      # Devise Trackable
      t.integer :sign_in_count, default: 0, null: false
      t.datetime :current_sign_in_at
      t.datetime :last_sign_in_at
      t.string :current_sign_in_ip
      t.string :last_sign_in_ip

      # Devise Confirmable
      t.string :confirmation_token
      t.datetime :confirmed_at
      t.datetime :confirmation_sent_at
      t.string :unconfirmed_email

      # Devise Recoverable
      t.string :reset_password_token
      t.datetime :reset_password_sent_at

      # Devise Rememberable
      t.datetime :remember_created_at

      t.timestamps
    end
    add_index :users, :email, unique: true
    add_index :users, :auth0_uid, unique: true
    add_index :users, :confirmation_token, unique: true
    add_index :users, :reset_password_token, unique: true
  end
end
