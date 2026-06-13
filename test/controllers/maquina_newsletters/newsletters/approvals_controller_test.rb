# frozen_string_literal: true

require "test_helper"

module MaquinaNewsletters
  module Newsletters
    class ApprovalsControllerTest < ActionDispatch::IntegrationTest
      setup do
        @routes = Engine.routes
        @auth_headers = {
          "HTTP_AUTHORIZATION" =>
            ActionController::HttpAuthentication::Basic.encode_credentials("test", "test")
        }
      end

      test "POST /newsletters/:newsletter_id/approval transitions draft to approved" do
        n = ::MaquinaNewsletters::Newsletter.create!(subject: "X", body: "<h1>Y</h1>")
        post "/backstage/newsletters/newsletters/#{n.id}/approval", headers: @auth_headers
        assert_response :redirect
        assert n.reload.approved?
      end

      test "DELETE /newsletters/:newsletter_id/approval returns to draft" do
        n = ::MaquinaNewsletters::Newsletter.create!(subject: "X", body: "<h1>Y</h1>")
        n.approve!
        delete "/backstage/newsletters/newsletters/#{n.id}/approval", headers: @auth_headers
        assert_response :redirect
        assert n.reload.draft?
      end
    end
  end
end
