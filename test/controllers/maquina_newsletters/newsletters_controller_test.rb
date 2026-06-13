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

    # T20 CRUD tests. The Phase 5 views (T24–T28) now exist, so the
    # view-dependent GET tests render real templates.

    test "GET /newsletters renders the index" do
      ::MaquinaNewsletters::Newsletter.create!(subject: "A", body: "<h1>A</h1>")
      get "/backstage/newsletters/newsletters", headers: @auth_headers
      assert_response :success
    end

    test "GET /newsletters?status= filters by status (spec §10)" do
      ::MaquinaNewsletters::Newsletter.create!(subject: "DraftSubject", body: "<h1>d</h1>", status: "draft")
      ::MaquinaNewsletters::Newsletter.create!(subject: "SentSubject", body: "<h1>s</h1>", status: "sent")

      get "/backstage/newsletters/newsletters", params: {status: "sent"}, headers: @auth_headers
      assert_response :success
      assert_match "SentSubject", response.body
      assert_no_match(/DraftSubject/, response.body)
    end

    test "GET /newsletters?status= with an unknown value falls back to all" do
      ::MaquinaNewsletters::Newsletter.create!(subject: "DraftSubject", body: "<h1>d</h1>", status: "draft")

      get "/backstage/newsletters/newsletters", params: {status: "bogus"}, headers: @auth_headers
      assert_response :success
      assert_match "DraftSubject", response.body
    end

    test "GET /newsletters/new renders the form" do
      get "/backstage/newsletters/newsletters/new", headers: @auth_headers
      assert_response :success
    end

    test "POST /newsletters creates a newsletter and redirects" do
      assert_difference -> { ::MaquinaNewsletters::Newsletter.count }, 1 do
        post "/backstage/newsletters/newsletters", headers: @auth_headers,
             params: { newsletter: { subject: "Hello", body: "<h1>Hi</h1>" } }
      end
      # After create, the controller redirects to the show page.
      assert_response :redirect
    end

    test "POST /newsletters with invalid data re-renders new with 422" do
      assert_no_difference -> { ::MaquinaNewsletters::Newsletter.count } do
        post "/backstage/newsletters/newsletters", headers: @auth_headers,
             params: { newsletter: { subject: "", body: "" } }
      end
      assert_response :unprocessable_entity
    end

    test "GET /newsletters/:id renders the show page" do
      n = ::MaquinaNewsletters::Newsletter.create!(subject: "X", body: "<h1>Y</h1>")
      get "/backstage/newsletters/newsletters/#{n.id}", headers: @auth_headers
      assert_response :success
    end

    test "GET /newsletters/:id/edit renders the form" do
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
  end
end
