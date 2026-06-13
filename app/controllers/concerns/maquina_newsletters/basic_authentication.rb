# frozen_string_literal: true

module MaquinaNewsletters
  # Optional HTTP Basic Auth, modeled on
  # rails/mission_control-jobs' BasicAuthentication concern.
  #
  # Authentication is NOT the engine's job by default — it belongs to the host's
  # base controller (see MaquinaNewsletters.base_controller_class). This concern
  # is a fallback for hosts whose base controller does not authenticate: it only
  # enforces anything when `http_basic_auth_enabled` is true. When enabled with a
  # configured user/password it challenges with those; when enabled without
  # credentials it locks everything with a 401 (fail closed).
  module BasicAuthentication
    extend ActiveSupport::Concern

    included do
      before_action :authenticate_by_http_basic
    end

    private
      def authenticate_by_http_basic
        return unless MaquinaNewsletters.http_basic_auth_enabled

        user, password = http_basic_authentication_credentials
        if user && password
          authenticate_or_request_with_http_basic("Newsletters") do |given_user, given_password|
            ActiveSupport::SecurityUtils.secure_compare(given_user, user) &
              ActiveSupport::SecurityUtils.secure_compare(given_password, password)
          end
        else
          request_http_basic_authentication
        end
      end

      def http_basic_authentication_credentials
        [ MaquinaNewsletters.http_basic_auth_user.presence,
          MaquinaNewsletters.http_basic_auth_password.presence ]
      end
  end
end
