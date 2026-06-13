# frozen_string_literal: true

# Stub BackstageController for the dummy app. In production, the host app
# (recuerd0) injects a real BackstageController via deploy.sh that inherits
# from ActionController::Base and is unauthenticated at the controller level.
# Authentication is handled by each gem's own mechanism (we use HTTP Basic
# Auth via BACKSTAGE_USER / BACKSTAGE_PASSWORD).
class BackstageController < ActionController::Base
  # The dummy app sets `include_all_helpers = false`, so view helpers are NOT
  # auto-mixed into every controller. In production the host app's real
  # BackstageController makes the maquina_components helpers available to the
  # engine views (the engine's controllers inherit from BackstageController).
  # We mirror that here by exposing the dummy ComponentsHelper — which
  # faithfully re-implements the maquina_components helper API (simple_table,
  # dropdown_menu_simple, toggle_group_simple, pagination_nav, icon_for) — to
  # all engine views that render through this controller.
  helper ComponentsHelper
end
