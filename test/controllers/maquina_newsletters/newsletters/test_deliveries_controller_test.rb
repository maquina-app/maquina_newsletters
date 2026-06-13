# frozen_string_literal: true

require "test_helper"

module MaquinaNewsletters
  module Newsletters
    class TestDeliveriesControllerTest < ActionDispatch::IntegrationTest
      setup do
        @routes = Engine.routes
        @auth_headers = {
          "HTTP_AUTHORIZATION" =>
            ActionController::HttpAuthentication::Basic.encode_credentials("test", "test")
        }
      end

      test "POST /newsletters/:newsletter_id/test_delivery delivers one email" do
        n = ::MaquinaNewsletters::Newsletter.create!(subject: "Hello", body: "<h1>Hi</h1>")
        perform_enqueued_jobs do
          assert_difference -> { ActionMailer::Base.deliveries.size }, 1 do
            post "/backstage/newsletters/newsletters/#{n.id}/test_delivery", headers: @auth_headers,
                 params: { test_email: "preview@example.com" }
          end
        end
        assert_equal "preview@example.com", ActionMailer::Base.deliveries.last.to.first
        assert n.reload.draft?, "Status should remain draft after test delivery"
      end

      test "POST /newsletters/:newsletter_id/test_delivery is allowed while approved" do
        n = ::MaquinaNewsletters::Newsletter.create!(subject: "Hello", body: "<h1>Hi</h1>")
        n.approve!
        perform_enqueued_jobs do
          assert_difference -> { ActionMailer::Base.deliveries.size }, 1 do
            post "/backstage/newsletters/newsletters/#{n.id}/test_delivery", headers: @auth_headers,
                 params: { test_email: "preview@example.com" }
          end
        end
        assert n.reload.approved?, "Status should remain approved after test delivery"
      end

      test "POST /newsletters/:newsletter_id/test_delivery on a sent newsletter returns 404" do
        n = ::MaquinaNewsletters::Newsletter.create!(subject: "Hello", body: "<h1>Hi</h1>")
        n.update!(status: "sent")
        post "/backstage/newsletters/newsletters/#{n.id}/test_delivery", headers: @auth_headers,
             params: { test_email: "preview@example.com" }
        assert_response :not_found
      end

      test "POST /newsletters/:newsletter_id/test_delivery with invalid email returns 422" do
        n = ::MaquinaNewsletters::Newsletter.create!(subject: "Hello", body: "<h1>Hi</h1>")
        post "/backstage/newsletters/newsletters/#{n.id}/test_delivery", headers: @auth_headers,
             params: { test_email: "not-an-email" }
        assert_response :unprocessable_entity
      end
    end
  end
end
