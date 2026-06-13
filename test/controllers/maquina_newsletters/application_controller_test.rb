# frozen_string_literal: true

require "test_helper"

module MaquinaNewsletters
  class ApplicationControllerTest < ActionDispatch::IntegrationTest
    # @routes = Engine.routes is required for engine controller tests.
    setup do
      @routes = Engine.routes
    end

    test "inherits from BackstageController" do
      assert MaquinaNewsletters::ApplicationController.ancestors.include?(::BackstageController),
             "ApplicationController should inherit from ::BackstageController"
    end

    test "is unauthenticated when accessed without credentials" do
      # Without credentials, HTTP Basic Auth returns 401.
      # The engine is mounted at /backstage/newsletters, so the index action
      # resolves to /backstage/newsletters/newsletters.
      get "/backstage/newsletters/newsletters"
      assert_response :unauthorized
    end

    test "is authenticated with correct credentials" do
      # With credentials, the request gets past Basic Auth and hits the
      # controller. Since NewslettersController#index doesn't exist yet,
      # we'll get a routing error or 404 — anything other than 401 is fine
      # for "auth passed".
      get "/backstage/newsletters/newsletters",
          headers: { "HTTP_AUTHORIZATION" => ActionController::HttpAuthentication::Basic.encode_credentials("test", "test") }
      assert_not_equal 401, response.status
    end
  end
end
