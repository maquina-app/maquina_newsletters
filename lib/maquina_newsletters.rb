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
    # `MaquinaNewsletters.configuration.recipient_scope`.
    def recipient_model
      configuration.recipient_model
    end

    def recipient_scope
      configuration.recipient_scope
    end

    def recipient_email_attr
      configuration.recipient_email_attr
    end

    def recipient_class
      configuration.recipient_class
    end

    def recipient_relation
      configuration.recipient_relation
    end

    # Controller integration readers (mirror mission_control-jobs).
    def base_controller_class
      configuration.base_controller_class
    end

    def http_basic_auth_enabled
      configuration.http_basic_auth_enabled
    end

    def http_basic_auth_user
      configuration.http_basic_auth_user
    end

    def http_basic_auth_password
      configuration.http_basic_auth_password
    end
  end
end
