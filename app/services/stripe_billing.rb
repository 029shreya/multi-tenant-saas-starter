class StripeBilling
  class Unconfigured < StandardError; end
  class AlreadySubscribed < StandardError; end
  class CheckoutPending < StandardError; end

  SUBSCRIPTION_EVENTS = %w[
    customer.subscription.created customer.subscription.updated customer.subscription.deleted
  ].freeze
  PORTAL_STATUSES = %w[active trialing past_due unpaid paused incomplete].freeze

  def self.configured?
    Stripe.api_key.present? && ENV.values_at("STRIPE_PRO_PRICE_ID", "STRIPE_WEBHOOK_SECRET").all?(&:present?)
  end

  def initialize(workspace)
    @workspace = workspace
  end

  def checkout(email:, return_url:)
    require_configuration!
    @workspace.with_lock do
      customer_id = @workspace.stripe_customer_id || create_customer(email)
      subscription = current_subscription
      raise AlreadySubscribed if subscription

      session_id = @workspace.stripe_checkout_session_id
      if session_id
        session = Stripe::Checkout::Session.retrieve(session_id)
        return session.url if session.status == "open"
        raise CheckoutPending if session.status == "complete" && @workspace.stripe_subscription_id != session.subscription
      end

      session = Stripe::Checkout::Session.create(
        {
          customer: customer_id, mode: "subscription",
          line_items: [{ price: ENV.fetch("STRIPE_PRO_PRICE_ID"), quantity: 1 }],
          success_url: return_url, cancel_url: return_url
        },
        { idempotency_key: "workroom-checkout-#{customer_id}-#{session_id || 'first'}" }
      )
      @workspace.update!(stripe_checkout_session_id: session.id)
      session.url
    end
  end

  def portal(return_url:)
    require_configuration!
    raise ActiveRecord::RecordNotFound if @workspace.stripe_customer_id.blank?

    options = { customer: @workspace.stripe_customer_id, return_url: return_url }
    options[:configuration] = ENV["STRIPE_PORTAL_CONFIGURATION_ID"].presence
    Stripe::BillingPortal::Session.create(options.compact).url
  end

  def self.handle(event)
    return if event.livemode

    object = event.data.object
    case event.type
    when *SUBSCRIPTION_EVENTS
      workspace = Workspace.find_by(stripe_customer_id: object.customer)
      new(workspace).sync_subscription(event_subscription: object) if workspace
    when "invoice.paid"
      workspace = Workspace.find_by(stripe_customer_id: object.customer)
      new(workspace).queue_invoice(object) if workspace && object.amount_paid.to_i.positive?
    end
  end

  def sync_subscription(event_subscription:)
    @workspace.with_lock do
      subscription = current_subscription
      if subscription
        @workspace.update!(stripe_subscription_id: subscription.id, subscription_status: subscription.status)
      elsif @workspace.stripe_subscription_id.nil? || @workspace.stripe_subscription_id == event_subscription.id
        @workspace.update!(stripe_subscription_id: event_subscription.id, subscription_status: "free")
      end
    end
  end

  def queue_invoice(invoice)
    receipt = ActsAsTenant.with_tenant(@workspace) do
      InvoiceReceipt.create_or_find_by!(stripe_invoice_id: invoice.id) do |record|
        record.number = invoice.number
        record.hosted_url = invoice.hosted_invoice_url
      end
    end
    InvoiceWorker.perform_async(@workspace.id, receipt.id) unless receipt.sent_at?
  end

  private

  def require_configuration!
    raise Unconfigured unless self.class.configured?
  end

  def create_customer(email)
    customer = Stripe::Customer.create(
      { email: email, name: @workspace.name, metadata: { workspace_id: @workspace.id.to_s } },
      { idempotency_key: "workroom-customer-#{@workspace.id}" }
    )
    @workspace.update!(stripe_customer_id: customer.id)
    customer.id
  end

  def current_subscription
    Stripe::Subscription.list(customer: @workspace.stripe_customer_id, status: "all").auto_paging_each.find do |subscription|
      PORTAL_STATUSES.include?(subscription.status) &&
        subscription.items.data.any? { |item| item.price.id == ENV.fetch("STRIPE_PRO_PRICE_ID") }
    end
  end
end
