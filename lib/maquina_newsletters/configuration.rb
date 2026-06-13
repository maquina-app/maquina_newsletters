# frozen_string_literal: true

module MaquinaNewsletters
  class Configuration
    attr_accessor :recipient_model, :recipient_scope, :recipient_email_attr

    def initialize
      @recipient_model      = "User"
      @recipient_scope      = :active
      @recipient_email_attr = :email_address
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
