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

ActiveRecord::Schema[7.2].define(version: 2026_11_27_000000) do
  create_table "invitations", force: :cascade do |t|
    t.integer "workspace_id", null: false
    t.string "email", null: false
    t.string "role", null: false
    t.string "token_digest", null: false
    t.datetime "expires_at", null: false
    t.datetime "accepted_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["token_digest"], name: "index_invitations_on_token_digest", unique: true
    t.index ["workspace_id"], name: "index_invitations_on_workspace_id"
    t.check_constraint "role IN ('admin', 'member')", name: "valid_invitation_role"
  end

  create_table "invoice_receipts", force: :cascade do |t|
    t.integer "workspace_id", null: false
    t.string "stripe_invoice_id", null: false
    t.string "number"
    t.string "hosted_url"
    t.datetime "sent_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["stripe_invoice_id"], name: "index_invoice_receipts_on_stripe_invoice_id", unique: true
    t.index ["workspace_id"], name: "index_invoice_receipts_on_workspace_id"
  end

  create_table "memberships", force: :cascade do |t|
    t.integer "workspace_id", null: false
    t.integer "user_id", null: false
    t.string "role", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_memberships_on_user_id"
    t.index ["workspace_id", "user_id"], name: "index_memberships_on_workspace_id_and_user_id", unique: true
    t.index ["workspace_id"], name: "index_memberships_on_workspace_id"
    t.index ["workspace_id"], name: "one_owner_per_workspace", unique: true, where: "role = 'owner'"
    t.check_constraint "role IN ('owner', 'admin', 'member')", name: "valid_membership_role"
  end

  create_table "projects", force: :cascade do |t|
    t.integer "workspace_id", null: false
    t.string "name", null: false
    t.text "description"
    t.string "status", default: "planned", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["workspace_id", "id"], name: "index_projects_on_workspace_id_and_id"
    t.index ["workspace_id"], name: "index_projects_on_workspace_id"
    t.check_constraint "status IN ('planned', 'active', 'done')", name: "valid_project_status"
  end

  create_table "users", force: :cascade do |t|
    t.string "email", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.boolean "super_admin", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
  end

  create_table "workspaces", force: :cascade do |t|
    t.string "name", null: false
    t.string "accent", default: "#6047e8", null: false
    t.string "stripe_customer_id"
    t.string "stripe_checkout_session_id"
    t.string "stripe_subscription_id"
    t.string "subscription_status", default: "free", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["stripe_customer_id"], name: "index_workspaces_on_stripe_customer_id", unique: true
    t.index ["stripe_subscription_id"], name: "index_workspaces_on_stripe_subscription_id", unique: true
  end

  add_foreign_key "invitations", "workspaces"
  add_foreign_key "invoice_receipts", "workspaces"
  add_foreign_key "memberships", "users"
  add_foreign_key "memberships", "workspaces"
  add_foreign_key "projects", "workspaces"
end
