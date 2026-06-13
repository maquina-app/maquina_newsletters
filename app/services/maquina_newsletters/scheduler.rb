# frozen_string_literal: true

module MaquinaNewsletters
  # Public entry point for kicking off a newsletter's send. A single path serves
  # both immediate sends and future-scheduled sends, and both batch_size 0 and
  # >0: it enqueues exactly one SendBatchJob (batch 0), which owns the
  # scheduled → sending transition and recipients_count (Sidecar A1/A3/A4).
  # There is no MarkSentIfCompleteJob (Pattern A cancelled, Sidecar A4).
  #
  # The scheduling itself lives on the rich model (Newsletter#enqueue_send); this
  # thin wrapper preserves the Scheduler.call(newsletter) call site.
  class Scheduler
    def self.call(newsletter)
      newsletter.enqueue_send
    end
  end
end
