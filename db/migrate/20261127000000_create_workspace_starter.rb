class CreateWorkspaceStarter < ActiveRecord::Migration[7.2]
  def change
    create_table :users do |t|
      t.string :email, null: false
      t.string :encrypted_password, null: false, default: ""
      t.string :reset_password_token
      t.datetime :reset_password_sent_at
      t.boolean :super_admin, default: false, null: false
      t.timestamps
    end
    add_index :users, :email, unique: true
    add_index :users, :reset_password_token, unique: true

    create_table :workspaces do |t|
      t.string :name, null: false
      t.string :accent, default: "#6047e8", null: false
      t.string :stripe_customer_id
      t.string :stripe_checkout_session_id
      t.string :stripe_subscription_id
      t.string :subscription_status, default: "free", null: false
      t.timestamps
    end
    add_index :workspaces, :stripe_customer_id, unique: true
    add_index :workspaces, :stripe_subscription_id, unique: true

    create_table :memberships do |t|
      t.references :workspace, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.string :role, null: false
      t.timestamps
    end
    add_index :memberships, %i[workspace_id user_id], unique: true
    add_index :memberships, :workspace_id, unique: true, where: "role = 'owner'", name: "one_owner_per_workspace"
    add_check_constraint :memberships, "role IN ('owner', 'admin', 'member')", name: "valid_membership_role"

    create_table :projects do |t|
      t.references :workspace, null: false, foreign_key: true
      t.string :name, null: false
      t.text :description
      t.string :status, null: false, default: "planned"
      t.timestamps
    end
    add_index :projects, %i[workspace_id id]
    add_check_constraint :projects, "status IN ('planned', 'active', 'done')", name: "valid_project_status"

    create_table :invitations do |t|
      t.references :workspace, null: false, foreign_key: true
      t.string :email, null: false
      t.string :role, null: false
      t.string :token_digest, null: false
      t.datetime :expires_at, null: false
      t.datetime :accepted_at
      t.timestamps
    end
    add_index :invitations, :token_digest, unique: true
    add_check_constraint :invitations, "role IN ('admin', 'member')", name: "valid_invitation_role"

    create_table :invoice_receipts do |t|
      t.references :workspace, null: false, foreign_key: true
      t.string :stripe_invoice_id, null: false
      t.string :number
      t.string :hosted_url
      t.datetime :sent_at
      t.timestamps
    end
    add_index :invoice_receipts, :stripe_invoice_id, unique: true
  end
end
