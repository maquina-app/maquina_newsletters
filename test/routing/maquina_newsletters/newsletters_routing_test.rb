# frozen_string_literal: true

require "test_helper"

module MaquinaNewsletters
  class NewslettersRoutingTest < ActionDispatch::IntegrationTest
    # The engine is mounted at /backstage/newsletters in the dummy app.
    # We test route recognition (path → controller#action) which works
    # with mounted engines. For generation, we verify against the
    # Engine's own LazyRouteSet directly.
    MOUNT_PREFIX = "/backstage/newsletters"

    def eng(path)
      "#{MOUNT_PREFIX}#{path}"
    end

    test "recognizes newsletter#index" do
      assert_recognizes(
        { controller: "maquina_newsletters/newsletters", action: "index" },
        eng("/newsletters")
      )
    end

    test "recognizes newsletter#show" do
      assert_recognizes(
        { controller: "maquina_newsletters/newsletters", action: "show", id: "1" },
        eng("/newsletters/1")
      )
    end

    test "recognizes POST /newsletters/:id/test_send" do
      assert_recognizes(
        { controller: "maquina_newsletters/newsletters", action: "test_send", id: "1" },
        { path: eng("/newsletters/1/test_send"), method: :post }
      )
    end

    test "recognizes PATCH /newsletters/:id/approve" do
      assert_recognizes(
        { controller: "maquina_newsletters/newsletters", action: "approve", id: "1" },
        { path: eng("/newsletters/1/approve"), method: :patch }
      )
    end

    test "recognizes PATCH /newsletters/:id/schedule" do
      assert_recognizes(
        { controller: "maquina_newsletters/newsletters", action: "schedule", id: "1" },
        { path: eng("/newsletters/1/schedule"), method: :patch }
      )
    end

    test "recognizes PATCH /newsletters/:id/unschedule" do
      assert_recognizes(
        { controller: "maquina_newsletters/newsletters", action: "unschedule", id: "1" },
        { path: eng("/newsletters/1/unschedule"), method: :patch }
      )
    end

    test "recognizes PATCH /newsletters/:id/back_to_draft" do
      assert_recognizes(
        { controller: "maquina_newsletters/newsletters", action: "back_to_draft", id: "1" },
        { path: eng("/newsletters/1/back_to_draft"), method: :patch }
      )
    end

    test "recognizes PATCH /newsletters/:id/send_now" do
      assert_recognizes(
        { controller: "maquina_newsletters/newsletters", action: "send_now", id: "1" },
        { path: eng("/newsletters/1/send_now"), method: :patch }
      )
    end

    test "recognizes GET /newsletters/preview" do
      # The preview route is non-standard (collection with literal
      # "preview" segment, not an :id). Use the engine's recognize_path
      # directly to avoid the host app's routes matching it as
      # newsletters#show with id="preview".
      recognized = MaquinaNewsletters::Engine.routes.recognize_path(
        eng("/newsletters/preview"), method: :get
      )
      assert_equal "maquina_newsletters/previews", recognized["controller"]
      assert_equal "show", recognized["action"]
    end

    test "recognizes engine root" do
      assert_recognizes(
        { controller: "maquina_newsletters/newsletters", action: "index" },
        MOUNT_PREFIX
      )
    end
  end
end
