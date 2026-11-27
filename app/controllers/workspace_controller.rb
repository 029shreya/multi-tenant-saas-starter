class WorkspaceController < ApplicationController
  before_action :authenticate_user!
  around_action :within_workspace
  helper_method :current_ability

  private

  def within_workspace
    @membership = current_user.memberships.includes(:workspace).find_by!(workspace_id: params[:workspace_id] || params[:id])
    @workspace = @membership.workspace
    ActsAsTenant.with_tenant(@workspace) { yield }
  end

  def current_ability
    @current_ability ||= Ability.new(@membership)
  end
end
