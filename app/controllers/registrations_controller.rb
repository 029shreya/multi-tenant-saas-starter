class RegistrationsController < Devise::RegistrationsController
  def create
    build_resource(sign_up_params)
    @workspace = Workspace.new(name: params.dig(:user, :workspace_name))
    User.transaction do
      user_valid = resource.valid?
      workspace_valid = @workspace.valid?
      raise ActiveRecord::Rollback unless user_valid && workspace_valid

      resource.save!
      @workspace.save!
      @workspace.memberships.create!(user: resource, role: :owner)
    end

    if resource.persisted?
      sign_up(resource_name, resource)
      redirect_to workspace_path(@workspace), notice: queue_welcome_email
    else
      clean_up_passwords(resource)
      set_minimum_password_length
      render :new, status: :unprocessable_content
    end
  rescue ActiveRecord::RecordNotUnique
    resource.errors.add(:email, :taken)
    clean_up_passwords(resource)
    set_minimum_password_length
    render :new, status: :unprocessable_content
  end

  private

  def sign_up_params
    params.require(:user).slice(:email, :password, :password_confirmation).permit!
  end

  def queue_welcome_email
    WelcomeWorker.perform_async(@workspace.id, resource.id)
    "Your workspace is ready."
  rescue RedisClient::Error => error
    Rails.logger.error("Welcome email could not be queued for workspace #{@workspace.id}: #{error.class}")
    "Your workspace is ready. The welcome email could not be queued."
  end
end
