ActiveAdmin.register Workspace do
  actions :index, :show
  menu priority: 1
  filter :name
  filter :subscription_status

  index do
    id_column
    column :name
    column :subscription_status
    column :created_at
    actions
  end

  show do
    attributes_table :id, :name, :subscription_status, :created_at, :updated_at
  end
end
