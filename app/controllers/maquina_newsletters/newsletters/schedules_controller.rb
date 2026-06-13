# frozen_string_literal: true

module MaquinaNewsletters
  module Newsletters
    class SchedulesController < ApplicationController
      include NewsletterScoped

      # POST /newsletters/:newsletter_id/schedule
      def create
        at = ::MaquinaNewsletters::Newsletter.compose_datetime(
          schedule_params[:scheduled_on], schedule_params[:scheduled_time]
        )
        @newsletter.schedule!(at: at, batch_size: schedule_params[:batch_size])
        ::MaquinaNewsletters::Scheduler.call(@newsletter)
        redirect_to(newsletter_path(@newsletter), notice: "Newsletter scheduled.", status: :see_other)
      rescue ArgumentError, ActiveRecord::RecordInvalid => e
        redirect_to(newsletter_path(@newsletter), alert: e.message, status: :see_other)
      end

      # DELETE /newsletters/:newsletter_id/schedule
      def destroy
        @newsletter.unschedule!
        redirect_to(newsletter_path(@newsletter), notice: "Newsletter unscheduled.", status: :see_other)
      end

      private

      def schedule_params
        params.expect(newsletter: [:scheduled_on, :scheduled_time, :batch_size])
      end
    end
  end
end
