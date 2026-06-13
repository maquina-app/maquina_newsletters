# frozen_string_literal: true

module MaquinaNewsletters
  # Loads the parent newsletter from params[:newsletter_id] for the nested
  # transition controllers (approvals, schedules, deliveries, etc.).
  module NewsletterScoped
    extend ActiveSupport::Concern

    included do
      before_action :set_newsletter
    end

    private

    def set_newsletter
      @newsletter = ::MaquinaNewsletters::Newsletter.find(params[:newsletter_id])
    end
  end
end
