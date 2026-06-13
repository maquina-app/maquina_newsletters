# frozen_string_literal: true

require "test_helper"

module MaquinaNewsletters
  class SendBatchJobTest < ActiveJob::TestCase
    include ActionMailer::TestHelper

    setup do
      MaquinaNewsletters::ExcludedEmail.delete_all
      # 3 active recipients resolve from the dummy users fixture:
      # alice@, bob@, carol@ (deleted_user excluded by the :active scope).
      @newsletter = MaquinaNewsletters::Newsletter.create!(
        subject: "Hello", body: "<h1>Hi</h1>"
      )
      @newsletter.schedule!(at: Time.current, batch_size: 1)
    end

    test "batch 0 transitions to sending and sets recipients_count" do
      assert @newsletter.scheduled?

      SendBatchJob.perform_now(@newsletter.id, 0)

      @newsletter.reload
      # batch_size 1 + 3 recipients means more batches remain, so it is still
      # sending (not yet sent) after the first batch.
      assert @newsletter.sending?
      assert_equal 3, @newsletter.recipients_count
    end

    test "batch_size 1 delivers one email and enqueues the next batch in ~1 day" do
      assert_emails 1 do
        SendBatchJob.perform_now(@newsletter.id, 0)
      end

      assert_enqueued_with(job: SendBatchJob, args: [@newsletter.id, 1])

      enqueued = enqueued_jobs.find { |j| j[:args] == [@newsletter.id, 1] }
      scheduled = Time.at(enqueued[:at])
      assert_operator scheduled, :>=, 23.hours.from_now
      assert_operator scheduled, :<=, 25.hours.from_now
    end

    test "the final batch marks the newsletter sent" do
      # 3 recipients, batch_size 1 → batches 0, 1, 2. Run them in order.
      SendBatchJob.perform_now(@newsletter.id, 0)
      SendBatchJob.perform_now(@newsletter.id, 1)

      assert @newsletter.reload.sending?

      assert_emails 1 do
        SendBatchJob.perform_now(@newsletter.id, 2)
      end

      @newsletter.reload
      assert @newsletter.sent?
      assert @newsletter.sent_at.present?
    end

    test "batch_size 0 delivers to everyone and marks sent in one batch" do
      @newsletter.schedule!(at: Time.current, batch_size: 0)

      assert_emails 3 do
        SendBatchJob.perform_now(@newsletter.id, 0)
      end

      @newsletter.reload
      assert @newsletter.sent?
      assert_equal 3, @newsletter.recipients_count
      # No follow-up batch enqueued: the single batch was the whole list.
      assert_no_enqueued_jobs only: SendBatchJob
    end

    test "idempotent guard: an already-sent newsletter delivers nothing" do
      @newsletter.start_sending!
      @newsletter.mark_sent!

      assert_no_emails do
        SendBatchJob.perform_now(@newsletter.id, 0)
      end

      assert_no_enqueued_jobs only: SendBatchJob
    end

    test "a wholly-unrecoverable run marks the newsletter failed and re-raises" do
      # Trigger a genuine failure without mocks: point the recipient_model at a
      # constant that does not exist, so resolved_recipients raises NameError
      # inside perform. Restore the global config afterward.
      original = MaquinaNewsletters.configuration.recipient_model
      MaquinaNewsletters.configuration.recipient_model = "NoSuchRecipientModel"

      assert_raises(NameError) do
        SendBatchJob.perform_now(@newsletter.id, 0)
      end

      assert @newsletter.reload.failed?
    ensure
      MaquinaNewsletters.configuration.recipient_model = original
    end
  end
end
