class WelcomeWorker
  include Sidekiq::Job

  def perform(workspace_id, user_id)
    workspace = Workspace.find_by(id: workspace_id)
    user = workspace&.users&.find_by(id: user_id)
    WorkspaceMailer.welcome(workspace, user).deliver_now if user
  end
end
