require "devise/orm/active_record"

Devise.setup do |config|
  config.mailer_sender = ENV.fetch("MAIL_FROM", "demo@workroom.example")
  config.secret_key = Rails.application.key_generator.generate_key("devise", 64).unpack1("H*")
  config.paranoid = true
  config.stretches = Rails.env.test? ? 1 : 12
  config.sign_out_via = :delete
end
