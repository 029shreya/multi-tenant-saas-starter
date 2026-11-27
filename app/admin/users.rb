ActiveAdmin.register User do
  actions :index, :show
  filter :email
  filter :super_admin

  index do
    id_column
    column :email
    column :super_admin
    column :created_at
    actions
  end

  show do
    attributes_table :id, :email, :super_admin, :created_at
  end
end
