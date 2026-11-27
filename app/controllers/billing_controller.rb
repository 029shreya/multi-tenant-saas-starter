class BillingController < WorkspaceController
  before_action :authorize_billing!

  rescue_from StripeBilling::Unconfigured do
    redirect_to workspace_billing_path(@workspace), alert: "Stripe test billing has not been configured.", status: :see_other
  end
  rescue_from StripeBilling::AlreadySubscribed, StripeBilling::CheckoutPending do
    redirect_to workspace_billing_path(@workspace), alert: "A subscription or completed checkout already exists. Open the billing portal to manage it.", status: :see_other
  end
  rescue_from Stripe::StripeError do |error|
    Rails.logger.warn("Stripe billing request failed: #{error.class}")
    redirect_to workspace_billing_path(@workspace), alert: "Stripe is temporarily unavailable. Try again.", status: :see_other
  end

  def show
  end

  def checkout
    url = StripeBilling.new(@workspace).checkout(email: current_user.email, return_url: billing_return_url)
    redirect_to url, allow_other_host: true, status: :see_other
  end

  def portal
    url = StripeBilling.new(@workspace).portal(return_url: billing_return_url)
    redirect_to url, allow_other_host: true, status: :see_other
  end

  private

  def authorize_billing!
    authorize! :manage_billing, @workspace
  end

  def billing_return_url
    workspace_billing_url(@workspace, **Rails.application.config.action_mailer.default_url_options)
  end
end
