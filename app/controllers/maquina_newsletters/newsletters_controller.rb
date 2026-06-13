# frozen_string_literal: true

module MaquinaNewsletters
  class NewslettersController < ApplicationController
    before_action :set_newsletter, only: %i[show edit update destroy approve schedule unschedule back_to_draft send_now test_send]

    # ---- T20: CRUD ----

    # GET /backstage/newsletters/newsletters
    def index
      @newsletters = ::MaquinaNewsletters::Newsletter.order(created_at: :desc)
      # Pagination will be added in T42 (deployment phase) once the index
      # view exists. For now, return all records.
    end

    # GET /backstage/newsletters/newsletters/new
    def new
      @newsletter = ::MaquinaNewsletters::Newsletter.new
    end

    # POST /backstage/newsletters/newsletters
    def create
      @newsletter = ::MaquinaNewsletters::Newsletter.new(newsletter_params)
      if @newsletter.save
        redirect_to(newsletter_path(@newsletter), notice: "Newsletter was created.")
      else
        render :new, status: :unprocessable_entity
      end
    end

    # GET /backstage/newsletters/newsletters/:id
    def show
    end

    # GET /backstage/newsletters/newsletters/:id/edit
    def edit
    end

    # PATCH/PUT /backstage/newsletters/newsletters/:id
    def update
      if @newsletter.update(newsletter_params)
        redirect_to(newsletter_path(@newsletter), notice: "Newsletter was updated.")
      else
        render :edit, status: :unprocessable_entity
      end
    end

    # DELETE /backstage/newsletters/newsletters/:id
    def destroy
      @newsletter.destroy
      redirect_to(newsletters_path, notice: "Newsletter was deleted.")
    end

    # ---- T21: state transition actions ----

    # PATCH /newsletters/:id/approve
    def approve
      @newsletter.approve!
      redirect_to(newsletter_path(@newsletter), notice: "Newsletter approved.")
    end

    # PATCH /newsletters/:id/schedule
    def schedule
      @newsletter.schedule!(at: schedule_params[:scheduled_at], batch_size: schedule_params[:batch_size])
      redirect_to(newsletter_path(@newsletter), notice: "Newsletter scheduled.")
    rescue ArgumentError, ActiveRecord::RecordInvalid => e
      redirect_to(newsletter_path(@newsletter), alert: e.message)
    end

    # PATCH /newsletters/:id/unschedule
    def unschedule
      @newsletter.unschedule!
      redirect_to(newsletter_path(@newsletter), notice: "Newsletter unscheduled.")
    end

    # PATCH /newsletters/:id/back_to_draft
    def back_to_draft
      @newsletter.back_to_draft!
      redirect_to(newsletter_path(@newsletter), notice: "Newsletter reverted to draft.")
    end

    # PATCH /newsletters/:id/send_now
    def send_now
      @newsletter.start_sending!
      ::MaquinaNewsletters::Scheduler.call(@newsletter)
      redirect_to(newsletter_path(@newsletter), notice: "Newsletter sending now.")
    end

    # ---- T22: test send (draft only) ----

    # POST /newsletters/:id/test_send
    def test_send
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

    private

    def set_newsletter
      @newsletter = ::MaquinaNewsletters::Newsletter.find(params[:id])
    end

    def newsletter_params
      params.expect(newsletter: [:subject, :body, :scheduled_at, :batch_size])
    end

    def schedule_params
      params.expect(newsletter: [:scheduled_at, :batch_size])
    end
  end
end
