require "test_helper"

class WorkspaceFlowsTest < ActionDispatch::IntegrationTest
  PASSWORD = "local-Test-Password123"

  setup do
    @owner = User.create!(email: "owner@example.test", password: PASSWORD)
    @member = User.create!(email: "member@example.test", password: PASSWORD)
    @admin = User.create!(email: "admin@example.test", password: PASSWORD)
    @workspace = Workspace.create!(name: "Studio")
    @other_workspace = Workspace.create!(name: "Other company")
    @workspace.memberships.create!(user: @owner, role: :owner)
    @workspace.memberships.create!(user: @member, role: :member)
    @workspace.memberships.create!(user: @admin, role: :admin)
    @other_workspace.memberships.create!(user: @admin, role: :owner)
    @other_project = ActsAsTenant.with_tenant(@other_workspace) { Project.create!(name: "Private roadmap") }
  end

  test "signup renders and creates an owner and workspace together" do
    get new_user_registration_path
    assert_response :ok
    assert_select "h1", "Create a workspace"

    invalid = { user: { workspace_name: "", email: "new@example.test", password: PASSWORD } }
    assert_no_difference %w[User.count Workspace.count Membership.count] do
      post user_registration_path, params: invalid
      assert_response :unprocessable_content
    end

    invalid[:user][:workspace_name] = "New studio"
    assert_difference %w[User.count Workspace.count Membership.count] do
      post user_registration_path, params: invalid
    end
    workspace = Workspace.find_by!(name: "New studio")
    assert_redirected_to workspace_path(workspace)
    assert_equal "owner", workspace.memberships.first.role
    assert_equal [workspace.id, workspace.users.first.id], WelcomeWorker.jobs.last.fetch("args")
    WelcomeWorker.drain
    assert_equal ["new@example.test"], ActionMailer::Base.deliveries.last.to
  end

  test "login shows projects and team and blocks other tenants and non-owner billing" do
    login(@admin)
    get workspace_path(@workspace)
    assert_response :ok
    assert_select "h1", "Projects"
    assert_select "a", "New project"
    get workspace_team_path(@workspace)
    assert_response :ok
    assert_select "option[value=admin]", count: 0
    get workspace_project_path(@workspace, @other_project)
    assert_response :not_found
    get workspace_billing_path(@workspace)
    assert_response :forbidden
    get workspace_billing_path(@other_workspace)
    assert_response :ok
  end

  test "signed-out invitee creates an account and can use the invitation once" do
    login(@owner)
    post workspace_invitations_path(@workspace), params: { invitation: { email: "Invited@example.test", role: "admin" } }
    assert_redirected_to workspace_team_path(@workspace)
    token = InvitationWorker.jobs.last.fetch("args").last
    InvitationWorker.drain
    assert_match(/join\?token=#{token}/, ActionMailer::Base.deliveries.last.body.decoded)

    delete destroy_user_session_path
    get join_path(token: token)
    assert_response :ok
    post join_path, params: { token: token, user: { password: PASSWORD, password_confirmation: PASSWORD } }
    assert_redirected_to workspace_path(@workspace)
    user = User.find_by!(email: "invited@example.test")
    assert_equal "admin", @workspace.memberships.find_by!(user: user).role
    post join_path, params: { token: token }
    assert_response :not_found
  end

  test "admin can invite members but cannot mint admins or owners" do
    login(@admin)
    %w[admin owner].each do |role|
      post workspace_invitations_path(@workspace), params: { invitation: { email: "someone@example.test", role: role } }
      assert_response :forbidden
    end
    assert_empty InvitationWorker.jobs
  end

  test "existing invitee must authenticate with the invited email" do
    token = "existing-account-invitation"
    ActsAsTenant.with_tenant(@workspace) do
      Invitation.create!(email: @admin.email, role: :member, token_digest: Digest::SHA256.hexdigest(token), expires_at: 1.day.from_now)
    end
    post join_path, params: { token: token, user: { password: PASSWORD } }
    assert_redirected_to new_user_session_path
    login(@member)
    post join_path, params: { token: token }
    assert_response :forbidden
    assert Invitation.for_token!(token).open?
    delete destroy_user_session_path
    login(@admin)
    post join_path, params: { token: token }
    assert_redirected_to workspace_path(@workspace)
    assert_equal "admin", @workspace.memberships.find_by!(user: @admin).role
  end

  test "devise sends and consumes reset links and revokes old JWTs" do
    token = ApiToken.issue(@owner)
    get new_user_password_path
    assert_response :ok
    post user_password_path, params: { user: { email: @owner.email } }
    assert_response :redirect
    delivery = ActionMailer::Base.deliveries.last
    assert_equal [@owner.email], delivery.to
    reset_token = delivery.body.decoded[/reset_password_token=([^"\s<]+)/, 1]
    assert reset_token.present?
    get edit_user_password_path(reset_password_token: reset_token)
    assert_response :ok
    put user_password_path, params: {
      user: { reset_password_token: reset_token, password: "DifferentPass123", password_confirmation: "DifferentPass123" }
    }
    assert_response :redirect
    assert_nil ApiToken.authenticate(token)
  end

  test "only a super admin can see the cross-tenant directory" do
    login(@owner)
    get admin_workspaces_path
    assert_response :forbidden
    @owner.update!(super_admin: true)
    get admin_workspaces_path
    assert_response :ok
    assert_includes response.body, @other_workspace.name
    get admin_users_path
    assert_response :ok
    assert_includes response.body, @member.email
    assert_not_includes response.body, @member.encrypted_password
    get workspace_path(@other_workspace)
    assert_response :not_found
  end

  private

  def login(user)
    post user_session_path, params: { user: { email: user.email, password: PASSWORD } }
    assert_response :redirect
  end
end
