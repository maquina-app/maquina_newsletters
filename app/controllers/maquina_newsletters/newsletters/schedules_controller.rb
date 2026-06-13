# frozen_string_literal: true

module MaquinaNewsletters
  module Newsletters
    class SchedulesController < ApplicationController
      include NewsletterScoped

      # POST /newsletters/:newsletter_id/schedule
      def create
        @newsletter.schedule!(at: schedule_params[:scheduled_at], batch_size: schedule_params[:batch_size])
        ::MaquinaNewsletters::Scheduler.call(@newsletter)
        redirect_to(newsletter_path(@newsletter), notice: "Newsletter scheduled.")
      rescue ArgumentError, ActiveRecord::RecordInvalid => e
        redirect_to(newsletter_path(@newsletter), alert: e.message)
      end

      # DELETE /newsletters/:newsletter_id/schedule
      def destroy
        @newsletter.unschedule!
        redirect_to(newsletter_path(@newsletter), notice: "Newsletter unscheduled.")
      end

      private

      def schedule_params
        params.expect(newsletter: [:scheduled_at, :batch_size])
      end
    end
  end
end
