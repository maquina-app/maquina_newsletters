# frozen_string_literal: true

module MaquinaNewsletters
  # Delivers one batch of a newsletter, then enqueues the next batch (a day
  # later) or marks the newsletter sent. A single code path covers both
  # "all-at-once" (batch_size == 0 → one batch with every recipient) and
  # multi-batch sends (Sidecar A4 — Pattern A is cancelled, no companion job).
  #
  # State ownership (Sidecar A1–A4, C3):
  #   - batch 0 owns the scheduled → sending transition and recipients_count.
  #   - each send is isolated so one bad address can't re-spam the batch on retry.
  #   - a wholly-unrecoverable run marks the newsletter failed and re-raises.
  class SendBatchJob < ApplicationJob
    def perform(newsletter_id, batch_index)
      newsletter = Newsletter.find(newsletter_id)

      # Idempotent guard: a terminal newsletter is never re-sent (protects
      # against double-trigger, e.g. schedule + send-now firing together).
      return if newsletter.sent? || newsletter.failed?

      recipients = newsletter.resolved_recipients

      if batch_index.zero?
        newsletter.start_sending! if newsletter.scheduled? # A1
        newsletter.update!(recipients_count: recipients.size) # A3
      end

      batch = newsletter.recipient_batch(recipients, batch_index) # A4

      failures = deliver_batch(newsletter, batch) # C3

      # A2: an entire non-empty batch that wholly failed is unrecoverable.
      if batch.any? && failures == batch.size
        raise "MaquinaNewsletters::SendBatchJob: every delivery in batch " \
              "#{batch_index} of newsletter #{newsletter_id} failed"
      end

      if newsletter.recipient_batch(recipients, batch_index + 1).any?
        self.class.set(wait: 1.day).perform_later(newsletter_id, batch_index + 1)
      else
        newsletter.mark_sent!
      end
    rescue StandardError => e # A2
      newsletter&.mark_failed!
      raise e
    end

    private

    # C3: isolate each send so a single failure doesn't roll back or re-send
    # the recipients already delivered earlier in this batch. Returns the
    # count of failed deliveries.
    def deliver_batch(newsletter, batch)
      batch.count do |email|
        NewsletterMailer.issue(newsletter, email).deliver_now
        false
      rescue StandardError => e
        Rails.logger.error(
          "MaquinaNewsletters::SendBatchJob: delivery to #{email} failed " \
          "for newsletter #{newsletter.id}: #{e.class}: #{e.message}"
        )
        true
      end
    end
  end
end
