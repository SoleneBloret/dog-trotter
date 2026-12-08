ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"
require_relative "support/fake_round_trip"

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    include FakeRoundTrip
  end
end

class ActionDispatch::IntegrationTest
  include FakeRoundTrip
  include Devise::Test::IntegrationHelpers
end
