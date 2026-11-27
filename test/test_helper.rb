ENV["RAILS_ENV"] = "test"
require_relative "../config/environment"
require "rails/test_help"
require "sidekiq/testing"
require "minitest/mock"

Sidekiq::Testing.fake!

class ActiveSupport::TestCase
  setup do
    Sidekiq::Job.clear_all
    ActionMailer::Base.deliveries.clear
  end
end
