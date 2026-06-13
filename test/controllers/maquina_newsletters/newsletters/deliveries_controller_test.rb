# frozen_string_literal: true

require "test_helper"

module MaquinaNewsletters
  module Newsletters
    class DeliveriesControllerTest < ActionDispatch::IntegrationTest
      setup do
        @routes = Engine.routes
        @auth_headers = {
          "HTTP_AUTHORIZATION" =>
            ActionController::HttpAuthentication::Basic.encode_credentials("test", "test")
        }
      end

      test "POST /newsletters/:newsletter_id/delivery starts sending" do
        n = ::MaquinaNewsletters::Newsletter.create!(subject: "X", body: "<h1>Y</h1>")
        n.approve!
        post "/backstage/newsletters/newsletters/#{n.id}/delivery", headers: @auth_headers
        assert_response :redirect
        assert n.reload.sending? || n.sent?
      end
    end
  end
end
