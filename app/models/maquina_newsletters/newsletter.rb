# frozen_string_literal: true

module MaquinaNewsletters
  class Newsletter < ApplicationRecord
    self.table_name = "maquina_newsletters_newsletters"

    STATUSES = %w[draft approved scheduled sending sent failed].freeze

    has_rich_text :body

    # --- Schedule form fields -------------------------------------------------
    # The UI schedules with a maquina_components date_picker (date only) plus a
    # time dropdown. They post as scheduled_on (yyyy-mm-dd) and scheduled_time
    # (HH:MM) and are composed into the scheduled_at datetime before validation,
    # so the order the two params are assigned doesn't matter. The getters fall
    # back to the stored scheduled_at so the form pre-populates on edit.
    attr_writer :scheduled_on, :scheduled_time
    before_validation :compose_scheduled_at

    validates :subject, presence: true, length: { maximum: 254 }
    validates :status,  inclusion: { in: STATUSES }
    validates :batch_size, numericality: { greater_than_or_equal_to: 0 }

    # status predicates
    def draft?     = status == "draft"
    def approved?  = status == "approved"
    def scheduled? = status == "scheduled"
    def sending?   = status == "sending"
    def sent?      = status == "sent"
    def failed?    = status == "failed"

    # Has at least one state-transition action available (drives whether the
    # show page renders an actions footer at all). sending/sent are terminal
    # for the UI — nothing to do but watch.
    def actionable? = !(sending? || sent?)

    # A test email may be sent while the newsletter is still being prepared,
    # but not once it is sending/sent or has failed.
    def test_sendable? = draft? || approved? || scheduled?

    # state transitions (called by controllers / jobs)
    def approve!;       update!(status: "approved"); end
    def schedule!(at:, batch_size:); update!(status: "scheduled", scheduled_at: at, batch_size: batch_size); end
    def unschedule!;    update!(status: "approved", scheduled_at: nil); end
    def back_to_draft!; update!(status: "draft",    scheduled_at: nil, batch_size: 0); end
    def start_sending!; update!(status: "sending"); end
    def mark_sent!;     update!(status: "sent", sent_at: Time.current); end
    def mark_failed!;   update!(status: "failed"); end

    def scheduled_on
      return @scheduled_on if defined?(@scheduled_on)
      scheduled_at&.to_date&.iso8601
    end

    def scheduled_time
      return @scheduled_time if defined?(@scheduled_time)
      scheduled_at&.strftime("%H:%M")
    end

    # Combine a "yyyy-mm-dd" date string and an "HH:MM" time string into a Time
    # in the app zone. Returns nil when no date is given. Used by the schedule
    # action (which gets the two parts straight from the form) and by
    # compose_scheduled_at (the create/edit path).
    def self.compose_datetime(date, time)
      date = date.to_s.strip
      return nil if date.empty?

      Time.zone.parse("#{date} #{time.to_s.strip.presence || '00:00'}")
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
      scope_name  = MaquinaNewsletters.recipient_scope
      attr_name   = MaquinaNewsletters.recipient_email_attr

      pool = model_class.public_send(scope_name).pluck(attr_name)
      excluded = MaquinaNewsletters::ExcludedEmail.pluck(:email)

      (pool.compact.map(&:downcase) - excluded.map(&:downcase)).uniq.sort
    end

    private

    # Composes scheduled_at from the virtual scheduled_on/scheduled_time form
    # fields. Runs only when at least one was assigned (i.e. a form was
    # submitted), so status-only transitions that touch scheduled_at directly
    # (schedule!/unschedule!/back_to_draft!) are left untouched.
    def compose_scheduled_at
      return unless defined?(@scheduled_on) || defined?(@scheduled_time)

      date = defined?(@scheduled_on) ? @scheduled_on : scheduled_at&.to_date&.iso8601
      time = defined?(@scheduled_time) ? @scheduled_time : scheduled_at&.strftime("%H:%M")
      self.scheduled_at = self.class.compose_datetime(date, time)
    end
  end
end
