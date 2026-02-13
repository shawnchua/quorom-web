# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_02_13_022911) do
  create_table "activities", force: :cascade do |t|
    t.string "action", null: false
    t.datetime "created_at", null: false
    t.text "description"
    t.json "metadata", default: {}
    t.integer "organization_id", null: false
    t.integer "task_id"
    t.datetime "updated_at", null: false
    t.integer "worker_id", null: false
    t.index ["action"], name: "index_activities_on_action"
    t.index ["organization_id", "created_at"], name: "index_activities_on_organization_id_and_created_at"
    t.index ["organization_id"], name: "index_activities_on_organization_id"
    t.index ["task_id"], name: "index_activities_on_task_id"
    t.index ["worker_id"], name: "index_activities_on_worker_id"
  end

  create_table "documents", force: :cascade do |t|
    t.text "content"
    t.datetime "created_at", null: false
    t.string "document_type", default: "note", null: false
    t.string "file_path"
    t.json "metadata", default: {}
    t.integer "organization_id", null: false
    t.integer "parent_id"
    t.string "slug", null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.integer "worker_id", null: false
    t.index ["organization_id", "document_type"], name: "index_documents_on_organization_id_and_document_type"
    t.index ["organization_id", "slug"], name: "index_documents_on_organization_id_and_slug", unique: true
    t.index ["organization_id"], name: "index_documents_on_organization_id"
    t.index ["parent_id"], name: "index_documents_on_parent_id"
    t.index ["worker_id"], name: "index_documents_on_worker_id"
  end

  create_table "organizations", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "name"
    t.json "settings"
    t.string "slug"
    t.datetime "updated_at", null: false
    t.index ["slug"], name: "index_organizations_on_slug"
  end

  create_table "tasks", force: :cascade do |t|
    t.integer "assignee_worker_id"
    t.datetime "completed_at"
    t.datetime "created_at", null: false
    t.integer "creator_worker_id"
    t.text "description"
    t.datetime "due_date"
    t.json "metadata", default: {}
    t.integer "organization_id", null: false
    t.string "priority", default: "medium"
    t.string "recurrence_rule"
    t.datetime "started_at"
    t.string "status", default: "pending"
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.index ["assignee_worker_id"], name: "index_tasks_on_assignee_worker_id"
    t.index ["creator_worker_id"], name: "index_tasks_on_creator_worker_id"
    t.index ["due_date"], name: "index_tasks_on_due_date"
    t.index ["organization_id", "priority"], name: "index_tasks_on_organization_id_and_priority"
    t.index ["organization_id", "status"], name: "index_tasks_on_organization_id_and_status"
    t.index ["organization_id"], name: "index_tasks_on_organization_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "auth0_uid"
    t.string "auth_provider", default: "devise"
    t.datetime "confirmation_sent_at"
    t.string "confirmation_token"
    t.datetime "confirmed_at"
    t.datetime "created_at", null: false
    t.datetime "current_sign_in_at"
    t.string "current_sign_in_ip"
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.datetime "last_sign_in_at"
    t.string "last_sign_in_ip"
    t.integer "organization_id", null: false
    t.datetime "remember_created_at"
    t.datetime "reset_password_sent_at"
    t.string "reset_password_token"
    t.string "role", default: "org_admin"
    t.integer "sign_in_count", default: 0, null: false
    t.string "unconfirmed_email"
    t.datetime "updated_at", null: false
    t.index ["auth0_uid"], name: "index_users_on_auth0_uid", unique: true
    t.index ["confirmation_token"], name: "index_users_on_confirmation_token", unique: true
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["organization_id"], name: "index_users_on_organization_id"
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
  end

  create_table "workers", force: :cascade do |t|
    t.string "api_key_hash"
    t.datetime "api_key_last_rotated_at"
    t.string "capabilities"
    t.json "configuration"
    t.datetime "created_at", null: false
    t.text "description"
    t.string "name"
    t.integer "organization_id", null: false
    t.string "role"
    t.string "status"
    t.datetime "updated_at", null: false
    t.index ["organization_id"], name: "index_workers_on_organization_id"
  end

  add_foreign_key "activities", "organizations"
  add_foreign_key "activities", "tasks"
  add_foreign_key "activities", "workers"
  add_foreign_key "documents", "documents", column: "parent_id"
  add_foreign_key "documents", "organizations"
  add_foreign_key "documents", "workers"
  add_foreign_key "tasks", "organizations"
  add_foreign_key "tasks", "workers", column: "assignee_worker_id"
  add_foreign_key "tasks", "workers", column: "creator_worker_id"
  add_foreign_key "users", "organizations"
  add_foreign_key "workers", "organizations"
end
