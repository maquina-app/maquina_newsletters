# frozen_string_literal: true

# MaquinaNewsletters configuration. See the engine README for details.
MaquinaNewsletters.configure do |config|
  # --- Recipients -----------------------------------------------------------
  # Which records receive a newsletter. recipient_model is a String constantized
  # at use-time; recipient_scope is a scope on it returning a relation; and
  # recipient_email_attr is the email column read from each record.
  config.recipient_model      = "User"
  config.recipient_scope      = :active
  config.recipient_email_attr = :email_address

  # --- Base controller / authentication -------------------------------------
  # The engine's controllers inherit from this controller. Authentication is the
  # HOST's responsibility — point this at your authenticated base controller so
  # whatever auth it enforces also protects the engine. Defaults to
  # "ActionController::Base" when unset (engine runs standalone, UNAUTHENTICATED).
  #
  # config.base_controller_class = "BackstageController"

  # Optional fallback for hosts whose base controller does NOT authenticate.
  # Off by default; enable with credentials to gate the engine with HTTP Basic
  # Auth. Leave disabled when your base controller already handles auth.
  #
  # config.http_basic_auth_enabled  = true
  # config.http_basic_auth_user     = ENV["NEWSLETTERS_USER"]
  # config.http_basic_auth_password = ENV["NEWSLETTERS_PASSWORD"]
end
