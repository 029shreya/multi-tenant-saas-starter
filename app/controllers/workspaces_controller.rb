class WorkspacesController < WorkspaceController
  skip_around_action :within_workspace, only: :index

  def index
    @workspaces = current_user.workspaces.order(:name)
  end

  def show
    @projects = Project.order(id: :desc).page(params[:page]).per(12)
  end
end
