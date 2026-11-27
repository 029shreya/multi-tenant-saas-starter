require "test_helper"

class StripeWebhooksTest < ActionDispatch::IntegrationTest
  setup do
    @prior_secret = ENV["STRIPE_WEBHOOK_SECRET"]
    @prior_price = ENV["STRIPE_PRO_PRICE_ID"]
    ENV["STRIPE_WEBHOOK_SECRET"] = "whsec_local_test"
    ENV["STRIPE_PRO_PRICE_ID"] = "price_pro"
    @workspace = Workspace.create!(name: "Billing studio", stripe_customer_id: "cus_1")
    @owner = User.create!(email: "billing@example.test", password: "StrongLocalPassword")
    @workspace.memberships.create!(user: @owner, role: :owner)
  end

  teardown do
    ENV["STRIPE_WEBHOOK_SECRET"] = @prior_secret
    ENV["STRIPE_PRO_PRICE_ID"] = @prior_price
  end

  test "rejects invalid signatures and sends one owner email for repeated paid invoices" do
    post "/webhooks/stripe", params: "{}", headers: { "Stripe-Signature" => "invalid" }
    assert_response :bad_request

    invoice = { id: "in_paid", customer: "cus_1", amount_paid: 1500, number: "1001", hosted_invoice_url: "https://invoice.stripe.com/example" }
    2.times do
      send_event("invoice.paid", invoice)
      assert_response :ok
    end
    send_event("invoice.paid", invoice.merge(id: "in_live"), livemode: true)
    assert_response :ok
    assert_equal 2, InvoiceWorker.jobs.size
    InvoiceWorker.drain

    assert_equal 1, ActionMailer::Base.deliveries.size
    assert_equal [@owner.email], ActionMailer::Base.deliveries.first.to
    assert_match(/1001/, ActionMailer::Base.deliveries.first.body.decoded)
  end

  test "subscription webhooks use current Stripe state even when events arrive out of order" do
    subscription = Stripe::StripeObject.construct_from(
      id: "sub_new", status: "active", items: { data: [{ price: { id: "price_pro" } }] }
    )
    Stripe::Subscription.stub(:list, Struct.new(:auto_paging_each).new([subscription])) do
      send_event("customer.subscription.deleted", { id: "sub_old", customer: "cus_1" })
    end
    assert_response :ok
    assert @workspace.reload.pro?
    assert_equal "sub_new", @workspace.stripe_subscription_id

    Stripe::Subscription.stub(:list, Struct.new(:auto_paging_each).new([])) do
      send_event("customer.subscription.deleted", { id: "sub_new", customer: "cus_1" })
    end
    assert_response :ok
    assert_equal "free", @workspace.reload.subscription_status
  end

  test "owner checkout uses the Pro price and reuses an open session" do
    post user_session_path, params: { user: { email: @owner.email, password: "StrongLocalPassword" } }
    session = Stripe::StripeObject.construct_from(
      id: "cs_test_pro", url: "https://checkout.stripe.com/example", status: "open"
    )
    create_session = lambda do |parameters, options|
      assert_equal "subscription", parameters.fetch(:mode)
      assert_equal "cus_1", parameters.fetch(:customer)
      assert_equal [{ price: "price_pro", quantity: 1 }], parameters.fetch(:line_items)
      assert_match(/workspaces\/#{@workspace.id}\/billing/, parameters.fetch(:success_url))
      assert options.fetch(:idempotency_key).present?
      session
    end

    Stripe.stub(:api_key, "sk_test_stub") do
      Stripe::Subscription.stub(:list, Struct.new(:auto_paging_each).new([])) do
        Stripe::Checkout::Session.stub(:create, create_session) do
          post checkout_workspace_billing_path(@workspace)
          assert_redirected_to session.url
        end
        Stripe::Checkout::Session.stub(:retrieve, session) do
          post checkout_workspace_billing_path(@workspace)
          assert_redirected_to session.url
        end
      end
      portal = Stripe::StripeObject.construct_from(url: "https://billing.stripe.com/example")
      create_portal = lambda do |parameters|
        assert_equal "cus_1", parameters.fetch(:customer)
        assert_match(/workspaces\/#{@workspace.id}\/billing/, parameters.fetch(:return_url))
        portal
      end
      Stripe::BillingPortal::Session.stub(:create, create_portal) do
        post portal_workspace_billing_path(@workspace)
        assert_redirected_to portal.url
      end
    end

    assert_equal session.id, @workspace.reload.stripe_checkout_session_id
    assert_equal "free", @workspace.subscription_status
  end

  private

  def send_event(type, object, livemode: false)
    body = { id: "evt_test", type: type, livemode: livemode, data: { object: object } }.to_json
    timestamp = Time.now.to_i
    signature = OpenSSL::HMAC.hexdigest("SHA256", ENV.fetch("STRIPE_WEBHOOK_SECRET"), "#{timestamp}.#{body}")
    post "/webhooks/stripe", params: body, headers: { "Stripe-Signature" => "t=#{timestamp},v1=#{signature}", "CONTENT_TYPE" => "application/json" }
  end
end
