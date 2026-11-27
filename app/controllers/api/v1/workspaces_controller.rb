module Api
  module V1
    class WorkspacesController < BaseController
      def index
        render_page(@user.memberships.includes(:workspace).order(:id)) do |membership|
          { id: membership.workspace_id, name: membership.workspace.name, role: membership.role }
        end
      end
    end
  end
end
