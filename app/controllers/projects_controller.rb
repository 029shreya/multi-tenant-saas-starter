class ProjectsController < WorkspaceController
  before_action :load_project, only: %i[show edit update destroy]

  def show
    authorize! :read, @project
  end

  def new
    @project = Project.new
    authorize! :create, @project
  end

  def create
    @project = Project.new(project_params)
    authorize! :create, @project
    if @project.save
      redirect_to workspace_project_path(@workspace, @project), notice: "Project created."
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
    authorize! :update, @project
  end

  def update
    authorize! :update, @project
    if @project.update(project_params)
      redirect_to workspace_project_path(@workspace, @project), notice: "Project updated."
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    authorize! :destroy, @project
    @project.destroy!
    redirect_to workspace_path(@workspace), notice: "Project deleted.", status: :see_other
  end

  private

  def load_project
    @project = Project.find(params[:id])
  end

  def project_params
    params.require(:project).permit(:name, :description, :status)
  end
end
