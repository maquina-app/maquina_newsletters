# frozen_string_literal: true

module MaquinaNewsletters
  class PreviewsController < ApplicationController
    # GET /backstage/newsletters/newsletters/:id/preview
    # Renders the email body the way the mailer would, used as the iframe
    # src on the Show view. Auth-protected like all engine routes (via
    # ApplicationController's HTTP Basic Auth).
    def show
      @newsletter = ::MaquinaNewsletters::Newsletter.find(params[:id])
      render template: "maquina_newsletters/newsletter_mailer/issue",
             layout: false
    end
  end
end
