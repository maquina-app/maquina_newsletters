# frozen_string_literal: true

module MaquinaNewsletters
  module Newsletters
    class DeliveriesController < ApplicationController
      include NewsletterScoped

      # POST /newsletters/:newsletter_id/delivery
      def create
        @newsletter.start_sending!
        ::MaquinaNewsletters::Scheduler.call(@newsletter)
        redirect_to(newsletter_path(@newsletter), notice: "Newsletter sending now.")
      end
    end
  end
end
