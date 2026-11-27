require_relative "boot"

require "rails"
require "active_model/railtie"
require "active_job/railtie"
require "active_record/railtie"
require "action_controller/railtie"
require "action_mailer/railtie"
require "action_view/railtie"
require "sprockets/railtie"
require "rails/test_unit/railtie"

Bundler.require(*Rails.groups)

module SaasStarter
  class Application < Rails::Application
    config.load_defaults 7.2
    config.action_mailer.default_url_options = URI.parse(
      ENV.fetch("APP_URL", "http://localhost:3000")
    ).then { |url| { host: url.host, port: url.port, protocol: url.scheme } }
    config.filter_parameters += %i[password token authorization secret]
  end
end
