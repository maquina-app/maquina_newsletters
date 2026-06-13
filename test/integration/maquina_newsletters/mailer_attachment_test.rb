# frozen_string_literal: true

require "test_helper"

module MaquinaNewsletters
  class MailerAttachmentTest < ActiveSupport::TestCase
    test "issue mail renders a body with an Active Storage image attachment" do
      blob = ActiveStorage::Blob.create_and_upload!(
        io: File.open(Rails.root.join("../fixtures/files/pixel.png")),
        filename: "pixel.png", content_type: "image/png"
      )
      n = ::MaquinaNewsletters::Newsletter.create!(subject: "With image",
            body: %(<div>Hello</div><action-text-attachment sgid="#{blob.attachable_sgid}"></action-text-attachment>))
      mail = ::MaquinaNewsletters::NewsletterMailer.issue(n, "x@example.com")
      assert_nothing_raised { mail.body.to_s }
    end
  end
end
