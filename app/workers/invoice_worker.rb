class InvoiceWorker
  include Sidekiq::Job

  def perform(workspace_id, receipt_id)
    workspace = Workspace.find_by(id: workspace_id)
    return unless workspace

    ActsAsTenant.with_tenant(workspace) do
      receipt = InvoiceReceipt.find_by(id: receipt_id)
      owner = workspace.memberships.find_by(role: :owner)&.user
      return unless receipt && owner

      receipt.with_lock do
        unless receipt.sent_at?
          WorkspaceMailer.invoice(workspace, receipt, owner).deliver_now
          receipt.update!(sent_at: Time.current)
        end
      end
    end
  end
end
