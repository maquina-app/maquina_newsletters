# frozen_string_literal: true

module MaquinaNewsletters
  module Newsletters
    class ApprovalsController < ApplicationController
      include NewsletterScoped

      # POST /newsletters/:newsletter_id/approval
      def create
        @newsletter.approve!
        redirect_to(newsletter_path(@newsletter), notice: "Newsletter approved.", status: :see_other)
      end

      # DELETE /newsletters/:newsletter_id/approval
      def destroy
        @newsletter.back_to_draft!
        redirect_to(newsletter_path(@newsletter), notice: "Newsletter reverted to draft.", status: :see_other)
      end
    end
  end
end
