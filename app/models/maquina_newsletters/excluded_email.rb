# frozen_string_literal: true

module MaquinaNewsletters
  class ExcludedEmail < ApplicationRecord
    self.table_name = "maquina_newsletters_excluded_emails"

    validates :email, presence: true,
                       format: { with: URI::MailTo::EMAIL_REGEXP },
                       uniqueness: { case_sensitive: false }

    before_validation :normalize_email

    private

    def normalize_email
      self.email = email.to_s.strip.downcase.presence
    end
  end
end
