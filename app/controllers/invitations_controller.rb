class InvitationsController < WorkspaceController
  skip_before_action :authenticate_user!, only: %i[show accept]
  skip_around_action :within_workspace, only: %i[show accept]
  before_action :load_invitation, only: %i[show accept]

  def create
    token = SecureRandom.urlsafe_base64(32)
    invitation = Invitation.new(
      params.require(:invitation).permit(:email, :role).merge(
        token_digest: Digest::SHA256.hexdigest(token), expires_at: 7.days.from_now
      )
    )
    authorize! :create, invitation
    invitation.save!
    InvitationWorker.perform_async(@workspace.id, invitation.id, token)
    redirect_to workspace_team_path(@workspace), notice: "Invitation queued."
  rescue RedisClient::Error => error
    invitation.destroy!
    Rails.logger.error("Invitation could not be queued for workspace #{@workspace.id}: #{error.class}")
    redirect_to workspace_team_path(@workspace), alert: "The email queue is unavailable. Please try again."
  rescue ActiveRecord::RecordInvalid => error
    redirect_to workspace_team_path(@workspace), alert: error.record.errors.full_messages.to_sentence
  end

  def show
  end

  def accept
    user = ActsAsTenant.with_tenant(@workspace) do
      credentials = current_user ? {} : params.fetch(:user, ActionController::Parameters.new).permit(:password, :password_confirmation)
      @invitation.accept!(user: current_user, credentials: credentials)
    end
    sign_in(user) unless user_signed_in?
    redirect_to workspace_path(@workspace), notice: "You joined the workspace.", status: :see_other
  rescue ActiveRecord::RecordInvalid => error
    @errors = error.record.errors.full_messages
    render :show, status: :unprocessable_content
  rescue ActiveRecord::RecordNotUnique
    @existing_user = true
    render :show, status: :conflict
  end

  private

  def load_invitation
    @invitation = Invitation.for_token!(params[:token])
    raise ActiveRecord::RecordNotFound unless @invitation.open?

    @workspace = @invitation.workspace
    @existing_user = User.exists?(email: @invitation.email)
    if action_name == "accept" && @existing_user && !user_signed_in?
      store_location_for(:user, join_path(token: params[:token]))
      redirect_to new_user_session_path, alert: "Sign in with the invited email first."
    end
  end
end
