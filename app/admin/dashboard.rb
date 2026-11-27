ActiveAdmin.register_page "Dashboard" do
  content title: "Operations" do
    columns do
      column do
        panel "Workspaces" do
          para pluralize(Workspace.count, "workspace")
          para link_to("View workspaces", admin_workspaces_path)
        end
      end
      column do
        panel "Users" do
          para pluralize(User.count, "user")
          para link_to("View users", admin_users_path)
        end
      end
    end
  end
end
