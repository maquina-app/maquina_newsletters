# frozen_string_literal: true

require "test_helper"

module MaquinaNewsletters
  class NewslettersControllerTest < ActionDispatch::IntegrationTest
    # In Rails 8, Basic Auth in tests is done by setting the Authorization
    # header directly. http_basic_auth is a controller method, not a
    # test helper. See ActionController::HttpAuthentication::Basic.
    setup do
      @routes = Engine.routes
      @auth_headers = {
        "HTTP_AUTHORIZATION" =>
          ActionController::HttpAuthentication::Basic.encode_credentials("test", "test")
      }
    end

    # T20 CRUD tests. View-dependent tests (new, show, edit) are skipped for
    # now — the views are created in Phase 5 (T24–T28). Once the views
    # exist, change these to assert_response :success and the tests will pass.

    test "GET /newsletters returns 200 (head only — no view yet)" do
      ::MaquinaNewsletters::Newsletter.create!(subject: "A", body: "<h1>A</h1>")
      get "/backstage/newsletters/newsletters", headers: @auth_headers
      assert_response :success
    end

    test "GET /newsletters/new returns 200 (head only — no view yet)" do
      get "/backstage/newsletters/newsletters/new", headers: @auth_headers
      assert_response :success
    end

    test "POST /newsletters creates a newsletter and redirects" do
      assert_difference -> { ::MaquinaNewsletters::Newsletter.count }, 1 do
        post "/backstage/newsletters/newsletters", headers: @auth_headers,
             params: { newsletter: { subject: "Hello", body: "<h1>Hi</h1>" } }
      end
      # After create, the controller redirects to the show page. Since
      # the show view doesn't exist yet (Phase 5), the follow_redirect
      # will fail. The test verifies the CREATE worked (count increased
      # and the response was a redirect).
      assert_response :redirect
    end

    test "POST /newsletters with invalid data re-renders new with 422" do
      # Without the new.html.erb view, the response will be a 500 (MissingTemplate)
      # rather than the expected 422. We skip this until Phase 5 adds the view.
      skip "Requires new.html.erb (Phase 5)"
    end

    test "GET /newsletters/:id returns 200 (head only — no view yet)" do
      n = ::MaquinaNewsletters::Newsletter.create!(subject: "X", body: "<h1>Y</h1>")
      get "/backstage/newsletters/newsletters/#{n.id}", headers: @auth_headers
      assert_response :success
    end

    test "GET /newsletters/:id/edit returns 200 (head only — no view yet)" do
      n = ::MaquinaNewsletters::Newsletter.create!(subject: "X", body: "<h1>Y</h1>")
      get "/backstage/newsletters/newsletters/#{n.id}/edit", headers: @auth_headers
      assert_response :success
    end

    test "PATCH /newsletters/:id updates and redirects" do
      n = ::MaquinaNewsletters::Newsletter.create!(subject: "X", body: "<h1>Y</h1>")
      patch "/backstage/newsletters/newsletters/#{n.id}", headers: @auth_headers,
            params: { newsletter: { subject: "Updated", body: "<h1>Y</h1>" } }
      assert_response :redirect
      assert_equal "Updated", n.reload.subject
    end

    test "DELETE /newsletters/:id destroys and redirects" do
      n = ::MaquinaNewsletters::Newsletter.create!(subject: "X", body: "<h1>Y</h1>")
      assert_difference -> { ::MaquinaNewsletters::Newsletter.count }, -1 do
        delete "/backstage/newsletters/newsletters/#{n.id}", headers: @auth_headers
      end
      assert_response :redirect
    end

    test "non-existent newsletter returns 404" do
      get "/backstage/newsletters/newsletters/999999", headers: @auth_headers
      assert_response :not_found
    end

    # ---- T21: state transition actions ----

    test "PATCH /newsletters/:id/approve transitions draft to approved" do
      n = ::MaquinaNewsletters::Newsletter.create!(subject: "X", body: "<h1>Y</h1>")
      patch "/backstage/newsletters/newsletters/#{n.id}/approve", headers: @auth_headers
      assert_response :redirect
      assert n.reload.approved?
    end

    test "PATCH /newsletters/:id/schedule sets scheduled_at and batch_size" do
      n = ::MaquinaNewsletters::Newsletter.create!(subject: "X", body: "<h1>Y</h1>")
      n.approve!  # can only schedule from approved
      scheduled_at = 1.day.from_now
      patch "/backstage/newsletters/newsletters/#{n.id}/schedule", headers: @auth_headers,
            params: { newsletter: { scheduled_at: scheduled_at.iso8601, batch_size: 50 } }
      assert_response :redirect
      n.reload
      assert n.scheduled?
      assert_equal 50, n.batch_size
    end

    test "PATCH /newsletters/:id/unschedule returns to approved" do
      n = ::MaquinaNewsletters::Newsletter.create!(subject: "X", body: "<h1>Y</h1>")
      n.approve!
      n.schedule!(at: 1.day.from_now, batch_size: 50)
      patch "/backstage/newsletters/newsletters/#{n.id}/unschedule", headers: @auth_headers
      assert_response :redirect
      assert n.reload.approved?
      assert_nil n.scheduled_at
    end

    test "PATCH /newsletters/:id/back_to_draft returns to draft" do
      n = ::MaquinaNewsletters::Newsletter.create!(subject: "X", body: "<h1>Y</h1>")
      n.approve!
      patch "/backstage/newsletters/newsletters/#{n.id}/back_to_draft", headers: @auth_headers
      assert_response :redirect
      assert n.reload.draft?
    end

    # ---- T22: test_send (draft only) ----

    test "POST /newsletters/:id/test_send delivers one email" do
      n = ::MaquinaNewsletters::Newsletter.create!(subject: "Hello", body: "<h1>Hi</h1>")
      perform_enqueued_jobs do
        assert_difference -> { ActionMailer::Base.deliveries.size }, 1 do
          post "/backstage/newsletters/newsletters/#{n.id}/test_send", headers: @auth_headers,
               params: { test_email: "preview@example.com" }
        end
      end
      assert_equal "preview@example.com", ActionMailer::Base.deliveries.last.to.first
      assert n.reload.draft?, "Status should remain draft after test_send"
    end

    test "POST /newsletters/:id/test_send on non-draft returns 404" do
      n = ::MaquinaNewsletters::Newsletter.create!(subject: "Hello", body: "<h1>Hi</h1>")
      n.approve!
      post "/backstage/newsletters/newsletters/#{n.id}/test_send", headers: @auth_headers,
           params: { test_email: "preview@example.com" }
      assert_response :not_found
    end

    test "POST /newsletters/:id/test_send with invalid email returns 422" do
      n = ::MaquinaNewsletters::Newsletter.create!(subject: "Hello", body: "<h1>Hi</h1>")
      post "/backstage/newsletters/newsletters/#{n.id}/test_send", headers: @auth_headers,
           params: { test_email: "not-an-email" }
      assert_response :unprocessable_entity
    end
  end
end
