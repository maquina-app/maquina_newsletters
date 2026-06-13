require "maquina_newsletters/version"
require "maquina_newsletters/engine"
require "maquina_newsletters/configuration"

module MaquinaNewsletters
  class << self
    # Returns the current Configuration (singleton per process).
    def configuration
      @configuration ||= Configuration.new
    end

    # Yields the Configuration to the block so callers can mutate it.
    # This is the standard pattern for gem configuration.
    #
    #   MaquinaNewsletters.configure do |config|
    #     config.recipient_scope = :subscribed
    #   end
    def configure
      yield configuration
    end

    # Delegate config readers to the singleton configuration.
    # This lets callers write `MaquinaNewsletters.recipient_scope` instead of
    # `MaquinaNewsletters.configuration.recipient_scope`. Controller integration
    # readers (base_controller_class, http_basic_auth_*) mirror
    # mission_control-jobs.
    delegate :recipient_model, :recipient_scope, :recipient_email_attr,
      :recipient_class, :recipient_relation,
      :base_controller_class, :http_basic_auth_enabled,
      :http_basic_auth_user, :http_basic_auth_password,
      to: :configuration
  end
end
