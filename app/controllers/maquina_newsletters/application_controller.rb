# frozen_string_literal: true

module MaquinaNewsletters
  # The engine's base controller inherits from a HOST-configurable controller
  # (mirrors rails/mission_control-jobs). Defaults to ActionController::Base so
  # the engine runs standalone; a host points
  # MaquinaNewsletters.base_controller_class at its own authenticated base
  # controller (e.g. "BackstageController"). Authentication is therefore the
  # host base controller's responsibility — the engine does not hardcode it.
  #
  # BasicAuthentication is an OPTIONAL fallback (off unless configured) for hosts
  # whose base controller does not already authenticate.
  class ApplicationController < MaquinaNewsletters.base_controller_class.constantize
    include BasicAuthentication
  end
end
