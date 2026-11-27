class StripeWebhooksController < ActionController::API
  def create
    secret = ENV["STRIPE_WEBHOOK_SECRET"]
    return head :service_unavailable if secret.blank?

    event = Stripe::Webhook.construct_event(request.raw_post, request.headers["Stripe-Signature"], secret)
    StripeBilling.handle(event)
    head :ok
  rescue Stripe::SignatureVerificationError, JSON::ParserError
    head :bad_request
  end
end
