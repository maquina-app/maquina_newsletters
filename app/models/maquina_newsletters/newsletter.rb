# frozen_string_literal: true

module MaquinaNewsletters
  class Newsletter < ApplicationRecord
    self.table_name = "maquina_newsletters_newsletters"

    STATUSES = %w[draft approved scheduled sending sent failed].freeze

    has_rich_text :body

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

    # state transitions (called by controllers / jobs)
    def approve!;       update!(status: "approved"); end
    def schedule!(at:, batch_size:); update!(status: "scheduled", scheduled_at: at, batch_size: batch_size); end
    def unschedule!;    update!(status: "approved", scheduled_at: nil); end
    def back_to_draft!; update!(status: "draft",    scheduled_at: nil, batch_size: 0); end
    def start_sending!; update!(status: "sending"); end
    def mark_sent!;     update!(status: "sent", sent_at: Time.current); end
    def mark_failed!;   update!(status: "failed"); end

    # Returns the array of email addresses this newsletter would be sent to:
    # queries configured recipient model + scope, plucks the email attribute,
    # subtracts the exclusion list. Output is downcased and deduped.
    def resolved_recipients
      model_class = MaquinaNewsletters.recipient_class
      scope_name  = MaquinaNewsletters.recipient_scope
      attr_name   = MaquinaNewsletters.recipient_email_attr

      pool = model_class.public_send(scope_name).pluck(attr_name)
      excluded = MaquinaNewsletters::ExcludedEmail.pluck(:email)

      (pool.compact.map(&:downcase) - excluded.map(&:downcase)).uniq
    end
  end
end
