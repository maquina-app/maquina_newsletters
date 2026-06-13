# frozen_string_literal: true

require "test_helper"

module MaquinaNewsletters
  class MailerAttachmentTest < ActiveSupport::TestCase
    test "issue mail renders a body image attachment as an absolute URL using the mailer host" do
      blob = ActiveStorage::Blob.create_and_upload!(
        io: File.open(Rails.root.join("../fixtures/files/pixel.png")),
        filename: "pixel.png", content_type: "image/png"
      )
      n = ::MaquinaNewsletters::Newsletter.create!(subject: "With image",
            body: %(<div>Hello</div><action-text-attachment sgid="#{blob.attachable_sgid}"></action-text-attachment>))

      mail = ::MaquinaNewsletters::NewsletterMailer.issue(n, "x@example.com")
      html = mail.html_part ? mail.html_part.body.decoded : mail.body.decoded

      # default_url_options host (example.com in the dummy test env), not the
      # renderer's placeholder example.org.
      host = ::ActionMailer::Base.default_url_options[:host]
      assert_match %r{<img[^>]+src="https?://#{Regexp.escape(host)}/rails/active_storage}, html
      assert_no_match(/example\.org/, html)
    end
  end
end
