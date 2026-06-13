# frozen_string_literal: true

module MaquinaNewsletters
  class Configuration
    attr_accessor :recipient_model, :recipient_scope, :recipient_email_attr

    # Controller integration (mirrors rails/mission_control-jobs).
    #
    # base_controller_class — the controller the engine's ApplicationController
    # inherits from, as a String constantized at load time. Defaults to
    # "ActionController::Base" so the engine works standalone. A host app points
    # this at its own authenticated base controller (e.g. "BackstageController"),
    # which is where authentication belongs — NOT in the engine.
    #
    # http_basic_auth_* — an OPTIONAL fallback for hosts whose base controller
    # does not already authenticate. Off by default; when enabled with a user
    # and password, the engine's BasicAuthentication concern enforces HTTP Basic
    # Auth. When the host's base controller handles auth, leave this disabled.
    attr_accessor :base_controller_class,
                  :http_basic_auth_enabled,
                  :http_basic_auth_user,
                  :http_basic_auth_password

    def initialize
      @recipient_model      = "User"
      @recipient_scope      = :active
      @recipient_email_attr = :email_address

      @base_controller_class    = "ActionController::Base"
      @http_basic_auth_enabled  = false
      @http_basic_auth_user     = nil
      @http_basic_auth_password = nil
    end

    # Constantizes the recipient_model string. Lazy so engines don't
    # have to know about the host's models at load time.
    def recipient_class
      recipient_model.constantize
    end

    # Calls the scope on the recipient class. Returns an ActiveRecord::Relation.
    def recipient_relation
      recipient_class.public_send(recipient_scope)
    end
  end
end
