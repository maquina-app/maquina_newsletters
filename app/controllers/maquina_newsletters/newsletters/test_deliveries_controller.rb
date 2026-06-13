# frozen_string_literal: true

module MaquinaNewsletters
  module Newsletters
    class TestDeliveriesController < ApplicationController
      include NewsletterScoped

      # POST /newsletters/:newsletter_id/test_delivery
      #
      # A test send delivers exactly one email to an arbitrary typed address,
      # ignoring batch size and schedule. Allowed while the newsletter is still
      # being prepared (draft/approved/scheduled); not once it is sending/sent
      # or has failed.
      def create
        unless @newsletter.test_sendable?
          return render(plain: t(".not_found"), status: :not_found)
        end
        test_email = params[:test_email].to_s
        if test_email.blank? || !test_email.match?(URI::MailTo::EMAIL_REGEXP)
          return render(plain: t(".invalid_email"), status: :unprocessable_entity)
        end
        ::MaquinaNewsletters::NewsletterMailer.issue(@newsletter, test_email).deliver_now
        redirect_to(newsletter_path(@newsletter), notice: t(".sent", email: test_email), status: :see_other)
      end
    end
  end
end
