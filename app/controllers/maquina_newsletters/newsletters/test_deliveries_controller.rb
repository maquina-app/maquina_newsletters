# frozen_string_literal: true

module MaquinaNewsletters
  module Newsletters
    class TestDeliveriesController < ApplicationController
      include NewsletterScoped

      # POST /newsletters/:newsletter_id/test_delivery
      def create
        unless @newsletter.draft?
          return render(plain: "Not Found", status: :not_found)
        end
        test_email = params[:test_email].to_s
        if test_email.blank? || !test_email.match?(URI::MailTo::EMAIL_REGEXP)
          return render(plain: "Invalid email", status: :unprocessable_entity)
        end
        ::MaquinaNewsletters::NewsletterMailer.issue(@newsletter, test_email).deliver_now
        redirect_to(newsletter_path(@newsletter), notice: "Test email sent to #{test_email}.")
      end
    end
  end
end
