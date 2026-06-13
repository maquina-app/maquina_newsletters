# frozen_string_literal: true

module MaquinaNewsletters
  class NewslettersController < ApplicationController
    before_action :set_newsletter, only: %i[show edit update destroy]

    # GET /backstage/newsletters/newsletters
    def index
      scope = ::MaquinaNewsletters::Newsletter.order(created_at: :desc)
      # Optional status filter (spec §10 filter pills). Ignore unknown values
      # so a bad ?status= param degrades to "All" rather than erroring.
      @status = params[:status].presence
      if @status && ::MaquinaNewsletters::Newsletter::STATUSES.include?(@status)
        scope = scope.where(status: @status)
      else
        @status = nil
      end
      @newsletters = scope
      # Pagination will be added in T42 (deployment phase). Once a Pagy
      # instance is available, pass it to pagination_nav in the index view.
    end

    # GET /backstage/newsletters/newsletters/new
    def new
      @newsletter = ::MaquinaNewsletters::Newsletter.new
    end

    # POST /backstage/newsletters/newsletters
    def create
      @newsletter = ::MaquinaNewsletters::Newsletter.new(newsletter_params)
      if @newsletter.save
        redirect_to(newsletter_path(@newsletter), notice: "Newsletter was created.", status: :see_other)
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
        redirect_to(newsletter_path(@newsletter), notice: "Newsletter was updated.", status: :see_other)
      else
        render :edit, status: :unprocessable_entity
      end
    end

    # DELETE /backstage/newsletters/newsletters/:id
    def destroy
      @newsletter.destroy
      redirect_to(newsletters_path, notice: "Newsletter was deleted.", status: :see_other)
    end

    private

    def set_newsletter
      @newsletter = ::MaquinaNewsletters::Newsletter.find(params[:id])
    end

    def newsletter_params
      # Composing an issue is about content; send timing and batching are set at
      # the schedule step (see Newsletters::SchedulesController).
      params.expect(newsletter: [:subject, :body])
    end
  end
end
