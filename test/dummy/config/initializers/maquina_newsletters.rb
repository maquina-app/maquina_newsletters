# frozen_string_literal: true

# Host configuration for the MaquinaNewsletters engine. In a real host app
# (recuerd0) this is written by deploy.sh. Here it makes the dummy app behave
# like a host: the engine's controllers inherit from BackstageController, which
# is where authentication lives.
MaquinaNewsletters.configure do |config|
  config.recipient_model      = "User"
  config.recipient_scope      = :active
  config.recipient_email_attr = :email_address

  # Inherit the host's authenticated base controller. The engine adds NO auth
  # of its own; BackstageController enforces HTTP Basic Auth.
  config.base_controller_class = "BackstageController"
end
