require "test_helper"

class ProjectsApiTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(email: "api@example.test", password: "StrongLocalPassword")
    @member = User.create!(email: "member@example.test", password: "StrongLocalPassword")
    @workspace = Workspace.create!(name: "Principal")
    @other = Workspace.create!(name: "Other")
    @workspace.memberships.create!(user: @user, role: :owner)
    @workspace.memberships.create!(user: @member, role: :member)
    @foreign_project = ActsAsTenant.with_tenant(@other) { Project.create!(name: "Private") }
  end

  test "requires JWT, limits workspaces and rows, and supports CRUD and pagination" do
    get api_v1_workspaces_path
    assert_response :unauthorized
    post api_v1_token_path, params: { email: @user.email, password: "incorrect" }, as: :json
    assert_response :unauthorized
    post api_v1_token_path, params: { email: @user.email, password: "StrongLocalPassword" }, as: :json
    assert_response :ok
    headers = { "Authorization" => "Bearer #{response.parsed_body.fetch('access_token')}" }
    get api_v1_workspaces_path, headers: headers
    assert_equal [@workspace.id], response.parsed_body.fetch("data").map { |workspace| workspace.fetch("id") }

    get api_v1_workspace_projects_path(@other), headers: headers
    assert_response :not_found
    get api_v1_workspace_project_path(@workspace, @foreign_project), headers: headers
    assert_response :not_found

    projects_path = api_v1_workspace_projects_path(@workspace)
    %w[First Second].each do |name|
      post projects_path, params: { project: { name: name, workspace_id: @other.id } }, headers: headers, as: :json
      assert_response :created
    end
    project_path = response.location
    get projects_path, params: { page: 2, per_page: 1 }, headers: headers
    assert_equal({ "page" => 2, "per_page" => 1, "total" => 2 }, response.parsed_body.fetch("pagination"))
    assert_equal ["Second"], response.parsed_body.fetch("data").map { |project| project.fetch("name") }

    patch project_path, params: { project: { status: "bad" } }, headers: headers, as: :json
    assert_response :unprocessable_content
    patch project_path, params: { project: { status: "active" } }, headers: headers, as: :json
    assert_response :ok
    assert_equal "active", response.parsed_body.fetch("status")
    delete project_path, headers: headers
    assert_response :no_content
  end

  test "browser session alone does not authenticate the API and members cannot edit" do
    post user_session_path, params: { user: { email: @user.email, password: "StrongLocalPassword" } }
    get api_v1_workspaces_path
    assert_response :unauthorized

    headers = { "Authorization" => "Bearer #{ApiToken.issue(@member)}" }
    path = api_v1_workspace_projects_path(@workspace)
    get path, headers: headers
    assert_response :ok
    post path, params: { project: { name: "Forbidden" } }, headers: headers, as: :json
    assert_response :forbidden
  end

  test "tenant-scoped models refuse queries without a workspace" do
    assert_raises(ActsAsTenant::Errors::NoTenantSet) { Project.count }
  end
end
