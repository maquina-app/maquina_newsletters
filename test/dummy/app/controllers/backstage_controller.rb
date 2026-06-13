# frozen_string_literal: true

# Host BackstageController for the dummy app. In production (recuerd0) this is
# the real backstage base controller injected by deploy.sh. The engine inherits
# from it (via MaquinaNewsletters.base_controller_class = "BackstageController"),
# so THIS is where authentication lives — the engine adds none of its own.
class BackstageController < ActionController::Base
  # HTTP Basic Auth for the whole backstage area, mirroring how Mission Control
  # Jobs / Solid Errors are gated. Credentials come from ENV
  # (BACKSTAGE_USER / BACKSTAGE_PASSWORD); see the per-environment defaults.
  before_action :authenticate_backstage

  private
    def authenticate_backstage
      authenticate_or_request_with_http_basic("Backstage") do |user, password|
        user == ENV.fetch("BACKSTAGE_USER", "") &&
          password == ENV.fetch("BACKSTAGE_PASSWORD", "")
      end
    end
end
