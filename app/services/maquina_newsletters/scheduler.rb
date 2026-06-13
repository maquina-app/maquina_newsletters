# frozen_string_literal: true

module MaquinaNewsletters
  # Placeholder scheduler. The real implementation comes in T31.
  # For now, when a newsletter transitions to sending, this just records
  # the intent — actual delivery wiring is set up in T29 (SendBatchJob)
  # and T30 (MarkSentIfCompleteJob).
  class Scheduler
    def self.call(newsletter)
      newsletter.update!(recipients_count: newsletter.resolved_recipients.size)
      # Enqueueing happens in T29/T30.
    end
  end
end
