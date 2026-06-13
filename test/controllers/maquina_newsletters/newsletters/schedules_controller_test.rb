# frozen_string_literal: true

require "test_helper"

module MaquinaNewsletters
  module Newsletters
    class SchedulesControllerTest < ActionDispatch::IntegrationTest
      setup do
        @routes = Engine.routes
        @auth_headers = {
          "HTTP_AUTHORIZATION" =>
            ActionController::HttpAuthentication::Basic.encode_credentials("test", "test")
        }
      end

      test "POST /newsletters/:newsletter_id/schedule sets scheduled_at and batch_size" do
        n = ::MaquinaNewsletters::Newsletter.create!(subject: "X", body: "<h1>Y</h1>")
        n.approve!  # can only schedule from approved
        scheduled = 1.day.from_now
        post "/backstage/newsletters/newsletters/#{n.id}/schedule", headers: @auth_headers,
             params: { newsletter: { scheduled_on: scheduled.to_date.iso8601,
                                     scheduled_time: scheduled.strftime("%H:%M"),
                                     batch_size: 50 } }
        assert_response :redirect
        n.reload
        assert n.scheduled?
        assert_equal 50, n.batch_size
        assert_equal scheduled.strftime("%Y-%m-%d %H:%M"), n.scheduled_at.strftime("%Y-%m-%d %H:%M")
      end

      test "scheduling a time that has already passed rolls forward to a future slot" do
        n = ::MaquinaNewsletters::Newsletter.create!(subject: "X", body: "<h1>Y</h1>")
        n.approve!
        past = 2.hours.ago
        post "/backstage/newsletters/newsletters/#{n.id}/schedule", headers: @auth_headers,
             params: { newsletter: { scheduled_on: past.to_date.iso8601,
                                     scheduled_time: past.strftime("%H:%M"),
                                     batch_size: 0 } }
        assert_response :redirect
        n.reload
        assert n.scheduled?
        assert n.scheduled_at > Time.current, "past time should roll forward to a future slot"
        assert_match(/next available slot/i, flash[:notice])
      end

      test "DELETE /newsletters/:newsletter_id/schedule returns to approved" do
        n = ::MaquinaNewsletters::Newsletter.create!(subject: "X", body: "<h1>Y</h1>")
        n.approve!
        n.schedule!(at: 1.day.from_now, batch_size: 50)
        delete "/backstage/newsletters/newsletters/#{n.id}/schedule", headers: @auth_headers
        assert_response :redirect
        assert n.reload.approved?
        assert_nil n.scheduled_at
      end
    end
  end
end
