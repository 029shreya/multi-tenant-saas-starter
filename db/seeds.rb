if Rails.env.development? && ENV["SEED_DEMO"] == "1"
  password = ENV.fetch("DEMO_PASSWORD")
  owner = User.find_or_create_by!(email: "owner@example.test") { |user| user.password = password }
  admin = User.find_or_create_by!(email: "admin@example.test") { |user| user.password = password }
  member = User.find_or_create_by!(email: "member@example.test") { |user| user.password = password }
  workspace = owner.workspaces.find_by(name: "Acme Studio")
  unless workspace
    Workspace.transaction do
      workspace = Workspace.create!(name: "Acme Studio")
      workspace.memberships.create!(user: owner, role: :owner)
      workspace.memberships.create!(user: admin, role: :admin)
      workspace.memberships.create!(user: member, role: :member)
    end
  end

  ActsAsTenant.with_tenant(workspace) do
    [
      ["Client onboarding", "Prepare the kickoff checklist and collect client requirements.", :planned],
      ["Website refresh", "Review the homepage, navigation, and content changes.", :active],
      ["Brand guidelines", "Publish the updated typography, colors, and examples.", :done]
    ].each do |name, description, status|
      Project.find_or_create_by!(name: name) { |project| project.assign_attributes(description: description, status: status) }
    end
  end
end
