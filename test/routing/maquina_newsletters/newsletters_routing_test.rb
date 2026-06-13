# frozen_string_literal: true

require "test_helper"

module MaquinaNewsletters
  class NewslettersRoutingTest < ActionDispatch::IntegrationTest
    # The engine is mounted at /backstage/newsletters in the dummy app.
    # We test route recognition (path → controller#action) which works
    # with mounted engines.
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

    test "recognizes POST /newsletters/:newsletter_id/approval" do
      assert_recognizes(
        { controller: "maquina_newsletters/newsletters/approvals", action: "create", newsletter_id: "1" },
        { path: eng("/newsletters/1/approval"), method: :post }
      )
    end

    test "recognizes DELETE /newsletters/:newsletter_id/approval" do
      assert_recognizes(
        { controller: "maquina_newsletters/newsletters/approvals", action: "destroy", newsletter_id: "1" },
        { path: eng("/newsletters/1/approval"), method: :delete }
      )
    end

    test "recognizes POST /newsletters/:newsletter_id/schedule" do
      assert_recognizes(
        { controller: "maquina_newsletters/newsletters/schedules", action: "create", newsletter_id: "1" },
        { path: eng("/newsletters/1/schedule"), method: :post }
      )
    end

    test "recognizes DELETE /newsletters/:newsletter_id/schedule" do
      assert_recognizes(
        { controller: "maquina_newsletters/newsletters/schedules", action: "destroy", newsletter_id: "1" },
        { path: eng("/newsletters/1/schedule"), method: :delete }
      )
    end

    test "recognizes POST /newsletters/:newsletter_id/delivery" do
      assert_recognizes(
        { controller: "maquina_newsletters/newsletters/deliveries", action: "create", newsletter_id: "1" },
        { path: eng("/newsletters/1/delivery"), method: :post }
      )
    end

    test "recognizes POST /newsletters/:newsletter_id/test_delivery" do
      assert_recognizes(
        { controller: "maquina_newsletters/newsletters/test_deliveries", action: "create", newsletter_id: "1" },
        { path: eng("/newsletters/1/test_delivery"), method: :post }
      )
    end

    test "recognizes GET /newsletters/:newsletter_id/preview" do
      assert_recognizes(
        { controller: "maquina_newsletters/newsletters/previews", action: "show", newsletter_id: "1" },
        eng("/newsletters/1/preview")
      )
    end

    test "recognizes engine root" do
      assert_recognizes(
        { controller: "maquina_newsletters/newsletters", action: "index" },
        MOUNT_PREFIX
      )
    end
  end
end
