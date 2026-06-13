# frozen_string_literal: true

module MaquinaNewsletters
  class ApplicationController < ::BackstageController
    # HTTP Basic Auth via the controller's request_http_basic_authentication
    # method, called from a before_action. This is more reliable than
    # http_basic_authenticate_with when the auth credentials come from
    # ENV vars (the macro evaluates at class load time and can be brittle
    # in tests).
    before_action :http_basic_auth

    private

    def http_basic_auth
      authenticate_or_request_with_http_basic("Backstage") do |name, password|
        name == ENV.fetch("BACKSTAGE_USER", "") &&
          password == ENV.fetch("BACKSTAGE_PASSWORD", "")
      end
    end
  end
end
