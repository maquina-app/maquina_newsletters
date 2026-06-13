# frozen_string_literal: true

# Stub BackstageController for the dummy app. In production, the host app
# (recuerd0) injects a real BackstageController via deploy.sh that inherits
# from ActionController::Base and is unauthenticated at the controller level.
# Authentication is handled by each gem's own mechanism (we use HTTP Basic
# Auth via BACKSTAGE_USER / BACKSTAGE_PASSWORD).
class BackstageController < ActionController::Base
end
