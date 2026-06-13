# frozen_string_literal: true

module MaquinaNewsletters
  module Newsletters
    class PreviewsController < ApplicationController
      include NewsletterScoped

      # GET /newsletters/:newsletter_id/preview
      # Renders the email body the way the mailer would, used as the iframe
      # src on the Show view. Auth-protected like all engine routes (via
      # ApplicationController's HTTP Basic Auth).
      def show
        render template: "maquina_newsletters/newsletter_mailer/issue",
               layout: false
      end
    end
  end
end
