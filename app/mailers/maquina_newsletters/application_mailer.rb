# frozen_string_literal: true

module MaquinaNewsletters
  class ApplicationMailer < ::ApplicationMailer
    # Make the engine's view helpers (notably newsletter_body, which renders the
    # rich-text body so Active Storage attachment URLs resolve against the host
    # app's routes) available to mailer templates.
    helper MaquinaNewsletters::ApplicationHelper
  end
end
