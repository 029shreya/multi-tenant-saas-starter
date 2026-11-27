key = ENV["STRIPE_SECRET_KEY"]
if key.present? && !key.start_with?("sk_test_", "rkcs_test_")
  raise "STRIPE_SECRET_KEY must start with sk_test_ or rkcs_test_"
end

Stripe.api_key = key
Stripe.max_network_retries = 2
