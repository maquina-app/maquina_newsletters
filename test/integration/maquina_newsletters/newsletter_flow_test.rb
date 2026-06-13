# frozen_string_literal: true

require "test_helper"

module MaquinaNewsletters
  # End-to-end flow (spec §13 Integration tests, Sidecar A1): drive the engine
  # the way an operator would — over HTTP, through the resourceful endpoints —
  # and prove a newsletter goes draft → approved → scheduled → sending → sent
  # with real mail delivery and real (test-adapter) jobs. No mocks/stubs.
  class NewsletterFlowTest < ActionDispatch::IntegrationTest
    include ActiveJob::TestHelper

    setup do
      @routes = Engine.routes
      @auth = {
        "HTTP_AUTHORIZATION" =>
          ActionController::HttpAuthentication::Basic.encode_credentials("test", "test")
      }
      # Recipients resolve from the dummy app's User fixtures: alice, bob, carol
      # are active; deleted_user is excluded by the :active scope.
    end

    test "full flow: draft → approved → scheduled → sending → sent over HTTP" do
      # Create (draft)
      assert_difference -> { Newsletter.count }, 1 do
        post "/backstage/newsletters/newsletters", headers: @auth,
             params: { newsletter: { subject: "Launch day", body: "<h1>Hello</h1>" } }
      end
      newsletter = Newsletter.order(:created_at).last
      assert newsletter.draft?

      # Approve (resourceful: POST .../approval)
      post "/backstage/newsletters/newsletters/#{newsletter.id}/approval", headers: @auth
      assert newsletter.reload.approved?

      # Schedule in the (recent) past so the wait_until job is immediately runnable,
      # with batch_size 2 → two batches across 3 recipients (a day apart).
      ActionMailer::Base.deliveries.clear
      past = 1.minute.ago
      post "/backstage/newsletters/newsletters/#{newsletter.id}/schedule", headers: @auth,
           params: { newsletter: { scheduled_on: past.to_date.iso8601,
                                   scheduled_time: past.strftime("%H:%M"),
                                   batch_size: 2 } }
      assert newsletter.reload.scheduled?
      assert_equal 2, newsletter.batch_size

      # Scheduling enqueues exactly one SendBatchJob (batch 0) — Sidecar A4.
      assert_enqueued_with(job: SendBatchJob, args: [newsletter.id, 0])

      # Fire the queue. Batch 0 delivers its slice and re-enqueues batch 1 with
      # wait: 1.day; drain the chain (each perform_enqueued_jobs runs the jobs
      # enqueued so far, ignoring the wait, and the next batch is enqueued
      # mid-run). Bounded to avoid any accidental infinite loop.
      10.times do
        break if enqueued_jobs.empty?
        perform_enqueued_jobs
      end

      newsletter.reload
      assert newsletter.sent?, "expected sent, got #{newsletter.status}"
      assert_equal 3, newsletter.recipients_count, "recipients_count set at batch 0 (Sidecar A3)"
      assert_equal 3, ActionMailer::Base.deliveries.size, "every active, non-excluded user got one email"
      assert_not_nil newsletter.sent_at

      recipients = ActionMailer::Base.deliveries.flat_map(&:to)
      assert_includes recipients, "alice@example.com"
      assert_not_includes recipients, "deleted-anon-12345@example.com"
    end

    test "send now delivers immediately to all recipients (batch_size 0)" do
      newsletter = Newsletter.create!(subject: "Blast", body: "<h1>Now</h1>", batch_size: 0)
      newsletter.approve!
      ActionMailer::Base.deliveries.clear

      perform_enqueued_jobs do
        post "/backstage/newsletters/newsletters/#{newsletter.id}/delivery", headers: @auth
      end

      assert newsletter.reload.sent?
      assert_equal 3, ActionMailer::Base.deliveries.size
    end

    test "test send delivers one email to the given address without changing state" do
      newsletter = Newsletter.create!(subject: "Draft", body: "<h1>Draft</h1>")
      ActionMailer::Base.deliveries.clear

      assert_no_difference -> { Newsletter.where.not(status: "draft").count } do
        post "/backstage/newsletters/newsletters/#{newsletter.id}/test_delivery", headers: @auth,
             params: { test_email: "reviewer@example.com" }
      end

      assert newsletter.reload.draft?, "test send must not change state"
      assert_equal 1, ActionMailer::Base.deliveries.size
      assert_equal ["reviewer@example.com"], ActionMailer::Base.deliveries.last.to
    end
  end
end
