module Api
  module V1
    class ProjectsController < BaseController
      around_action :within_workspace
      before_action :load_project, only: %i[show update destroy]

      def index
        @ability.authorize! :read, Project
        render_page(Project.order(:id)) { |project| project_data(project) }
      end

      def show
        @ability.authorize! :read, @project
        render json: project_data(@project)
      end

      def create
        project = Project.new(project_params)
        @ability.authorize! :create, project
        project.save!
        render json: project_data(project), status: :created, location: api_v1_workspace_project_path(@workspace, project)
      end

      def update
        @ability.authorize! :update, @project
        @project.update!(project_params)
        render json: project_data(@project)
      end

      def destroy
        @ability.authorize! :destroy, @project
        @project.destroy!
        head :no_content
      end

      private

      def within_workspace
        membership = @user.memberships.includes(:workspace).find_by!(workspace_id: params[:workspace_id])
        @workspace = membership.workspace
        @ability = Ability.new(membership)
        ActsAsTenant.with_tenant(@workspace) { yield }
      end

      def load_project
        @project = Project.find(params[:id])
      end

      def project_params
        params.require(:project).permit(:name, :description, :status)
      end

      def project_data(project)
        project.as_json(only: %i[id name description status created_at updated_at])
      end
    end
  end
end
