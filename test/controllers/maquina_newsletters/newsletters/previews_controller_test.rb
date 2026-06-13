# frozen_string_literal: true

require "test_helper"

module MaquinaNewsletters
  module Newsletters
    class PreviewsControllerTest < ActionDispatch::IntegrationTest
      setup do
        @routes = Engine.routes
        @auth_headers = {
          "HTTP_AUTHORIZATION" =>
            ActionController::HttpAuthentication::Basic.encode_credentials("test", "test")
        }
        @newsletter = ::MaquinaNewsletters::Newsletter.create!(
          subject: "Preview",
          body: "<h1>Body</h1>"
        )
      end

      test "GET /newsletters/:newsletter_id/preview returns the email body as HTML" do
        get "/backstage/newsletters/newsletters/#{@newsletter.id}/preview", headers: @auth_headers
        assert_response :success
        # The mailer view renders the body inside <div class="mn-body">
        assert_match "<h1>Body</h1>", response.body
      end
    end
  end
end
