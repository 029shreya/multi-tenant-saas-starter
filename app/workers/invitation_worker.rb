class InvitationWorker
  include Sidekiq::Job

  def perform(workspace_id, invitation_id, token)
    workspace = Workspace.find_by(id: workspace_id)
    return unless workspace

    ActsAsTenant.with_tenant(workspace) do
      invitation = Invitation.find_by(id: invitation_id)
      WorkspaceMailer.invitation(workspace, invitation, token).deliver_now if invitation&.open?
    end
  end
end
