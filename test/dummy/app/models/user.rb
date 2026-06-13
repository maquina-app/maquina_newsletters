class User < ApplicationRecord
  # Mirrors the production user anonymization contract:
  # `deleted-%` emails are anonymized; :active scope excludes them.
  scope :active, -> { where("email_address NOT LIKE ?", "deleted-%") }
end
