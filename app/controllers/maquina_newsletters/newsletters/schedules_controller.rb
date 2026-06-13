# frozen_string_literal: true

module MaquinaNewsletters
  module Newsletters
    class SchedulesController < ApplicationController
      include NewsletterScoped

      # POST /newsletters/:newsletter_id/schedule
      def create
        requested = ::MaquinaNewsletters::Newsletter.compose_datetime(
          schedule_params[:scheduled_on], schedule_params[:scheduled_time]
        )
        at = future_send_time(requested)

        @newsletter.schedule!(at: at, batch_size: schedule_params[:batch_size])
        ::MaquinaNewsletters::Scheduler.call(@newsletter)

        notice =
          if requested && at != requested
            "That time had already passed — scheduled for the next available slot, #{I18n.l(at, format: :short)}."
          else
            "Newsletter scheduled for #{I18n.l(at, format: :short)}."
          end
        redirect_to(newsletter_path(@newsletter), notice: notice, status: :see_other)
      rescue ArgumentError, ActiveRecord::RecordInvalid => e
        redirect_to(newsletter_path(@newsletter), alert: e.message, status: :see_other)
      end

      # DELETE /newsletters/:newsletter_id/schedule
      def destroy
        @newsletter.unschedule!
        redirect_to(newsletter_path(@newsletter), notice: "Newsletter unscheduled.", status: :see_other)
      end

      private

      # Keep the requested time if it's in the future; otherwise (e.g. today at a
      # time-of-day that's already past) roll forward to the next 30-minute slot
      # so a send never gets queued in the past.
      def future_send_time(requested)
        return requested if requested.nil? || requested > Time.current

        next_half_hour
      end

      def next_half_hour
        now = Time.current.change(sec: 0)
        (now.min < 30) ? now.change(min: 30) : now.change(min: 0) + 1.hour
      end

      def schedule_params
        params.expect(newsletter: [:scheduled_on, :scheduled_time, :batch_size])
      end
    end
  end
end
