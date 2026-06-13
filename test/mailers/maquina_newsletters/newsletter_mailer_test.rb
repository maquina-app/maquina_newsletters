# frozen_string_literal: true

require "test_helper"

module MaquinaNewsletters
  class NewsletterMailerTest < ActionMailer::TestCase
    setup do
      @newsletter = MaquinaNewsletters::Newsletter.create!(
        subject: "Test Issue #1",
        body: "<h1>Hello!</h1>"
      )
    end

    test "issue delivers to the recipient" do
      mail = NewsletterMailer.issue(@newsletter, "test@example.com")
      assert_equal "Test Issue #1", mail.subject
      assert_equal ["test@example.com"], mail.to
    end

    test "issue uses the host's ApplicationMailer default from" do
      mail = NewsletterMailer.issue(@newsletter, "test@example.com")
      # The dummy app's ::ApplicationMailer sets default from: "noreply@example.com"
      assert_includes mail.from, "noreply@example.com"
    end

    test "issue produces a multipart email with html and text parts" do
      mail = NewsletterMailer.issue(@newsletter, "test@example.com").message
      # The dummy host's mailer layout embeds the brand logo as an inline image,
      # so the top level is multipart/related wrapping the html+text alternative.
      assert mail.multipart?
      assert_equal "text/html", mail.html_part.mime_type
      assert_equal "text/plain", mail.text_part.mime_type
    end

    test "issue embeds the brand logo as an inline image referenced by the html" do
      mail = NewsletterMailer.issue(@newsletter, "test@example.com").message
      logo = mail.attachments["maquina_logo.png"]
      assert logo, "expected an inline maquina_logo.png attachment"
      assert_equal "image/png", logo.mime_type
      assert_match(/src="cid:#{Regexp.escape(logo.cid)}"/, mail.html_part.body.to_s)
    end

    test "html part includes the body" do
      mail = NewsletterMailer.issue(@newsletter, "test@example.com").message
      assert_match "<h1>Hello!</h1>", mail.html_part.body.to_s
    end

    test "text part is a plain-text fallback" do
      mail = NewsletterMailer.issue(@newsletter, "test@example.com").message
      assert_match "Hello", mail.text_part.body.to_s
      # No HTML tags in the text version
      assert_no_match(/<h1>/, mail.text_part.body.to_s)
    end

    test "image constraints are present in the html part" do
      mail = NewsletterMailer.issue(@newsletter, "test@example.com").message
      assert_match "max-width: 100%", mail.html_part.body.to_s
      assert_match "!important", mail.html_part.body.to_s
    end
  end
end
