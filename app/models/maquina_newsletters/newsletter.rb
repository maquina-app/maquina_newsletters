# frozen_string_literal: true

module MaquinaNewsletters
  class Newsletter < ApplicationRecord
    self.table_name = "maquina_newsletters_newsletters"

    STATUSES = %w[draft approved scheduled sending sent failed].freeze

    has_rich_text :body

    validates :subject, presence: true, length: {maximum: 254}
    validates :status, inclusion: {in: STATUSES}
    validates :batch_size, numericality: {greater_than_or_equal_to: 0}

    # status predicates
    def draft? = status == "draft"
    def approved? = status == "approved"
    def scheduled? = status == "scheduled"
    def sending? = status == "sending"
    def sent? = status == "sent"
    def failed? = status == "failed"

    # Has at least one state-transition action available (drives whether the
    # show page renders an actions footer at all). sending/sent are terminal
    # for the UI — nothing to do but watch.
    def actionable? = !(sending? || sent?)

    # A test email may be sent while the newsletter is still being prepared,
    # but not once it is sending/sent or has failed.
    def test_sendable? = draft? || approved? || scheduled?

    # state transitions (called by controllers / jobs)
    def approve!
      update!(status: "approved")
    end

    def schedule!(at:, batch_size:)
      update!(status: "scheduled", scheduled_at: at, batch_size: batch_size)
    end

    def unschedule!
      update!(status: "approved", scheduled_at: nil)
    end

    def back_to_draft!
      update!(status: "draft", scheduled_at: nil, batch_size: 0)
    end

    def start_sending!
      update!(status: "sending")
    end

    def mark_sent!
      update!(status: "sent", sent_at: Time.current)
    end

    def mark_failed!
      update!(status: "failed")
    end

    # The schedule form's time dropdown pre-selects this (the time-of-day part of
    # the stored scheduled_at). The date picker reads scheduled_at directly.
    def scheduled_time
      scheduled_at&.strftime("%H:%M")
    end

    # Combine a "yyyy-mm-dd" date string and an "HH:MM" time string into a Time
    # in the app zone. Returns nil when no date is given. Used by the schedule
    # action, which gets the two parts straight from the form.
    def self.compose_datetime(date, time)
      date = date.to_s.strip
      return nil if date.empty?

      Time.zone.parse("#{date} #{time.to_s.strip.presence || "00:00"}")
    end

    # Enqueues the first batch of this newsletter's send. A single path serves
    # both immediate sends and future-scheduled sends, and both batch_size 0 and
    # >0: SendBatchJob (batch 0) owns the scheduled → sending transition and
    # recipients_count (Sidecar A1/A3/A4). There is no MarkSentIfCompleteJob.
    def enqueue_send
      SendBatchJob
        .set(wait_until: scheduled_at || Time.current)
        .perform_later(id, 0)
    end

    # Returns the slice of +recipients+ that belongs to the batch at +index+.
    # batch_size 0 (Sidecar A4) means a single batch of everyone.
    def recipient_batch(recipients, index)
      slice_size = batch_size.zero? ? recipients.size : batch_size
      return [] if slice_size.zero?

      recipients.each_slice(slice_size).to_a[index] || []
    end

    # Returns the array of email addresses this newsletter would be sent to:
    # queries configured recipient model + scope, plucks the email attribute,
    # subtracts the exclusion list. Output is downcased, deduped, and sorted.
    #
    # The result is sorted (Sidecar C1) to give a STABLE order. SendBatchJob
    # re-queries this list at the start of each batch (spec §6) and slices it
    # by index; without a deterministic order, recipients could shift between
    # day-apart batches and be double-sent or skipped. Sorting in Ruby (not
    # via SQL ORDER BY) keeps the order stable across DB adapters.
    def resolved_recipients
      model_class = MaquinaNewsletters.recipient_class
      scope_name = MaquinaNewsletters.recipient_scope
      attr_name = MaquinaNewsletters.recipient_email_attr

      pool = model_class.public_send(scope_name).pluck(attr_name)
      excluded = MaquinaNewsletters::ExcludedEmail.pluck(:email)

      (pool.compact.map(&:downcase) - excluded.map(&:downcase)).uniq.sort
    end
  end
end
