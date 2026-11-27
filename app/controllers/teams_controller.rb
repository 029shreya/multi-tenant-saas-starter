class TeamsController < WorkspaceController
  def show
    @memberships = @workspace.memberships.includes(:user).order(:id)
  end
end
