# frozen_string_literal: true

require "test_helper"

module MaquinaNewsletters
  class NewsletterTest < ActiveSupport::TestCase
    setup do
      MaquinaNewsletters::ExcludedEmail.delete_all
    end

    test "is invalid without a subject" do
      n = MaquinaNewsletters::Newsletter.new(body: "<h1>Hi</h1>")
      assert_not n.valid?
      assert_includes n.errors[:subject], "can't be blank"
    end

    test "is invalid when subject exceeds 254 chars" do
      n = MaquinaNewsletters::Newsletter.new(subject: "a" * 255, body: "<h1>Hi</h1>")
      assert_not n.valid?
      assert_includes n.errors[:subject], "is too long (maximum is 254 characters)"
    end

    test "is invalid with an unknown status" do
      n = MaquinaNewsletters::Newsletter.new(subject: "x", body: "<h1>Hi</h1>", status: "unknown")
      assert_not n.valid?
      assert_includes n.errors[:status], "is not included in the list"
    end

    test "is valid with a subject, body, and default status" do
      n = MaquinaNewsletters::Newsletter.new(subject: "Hello", body: "<h1>Hi</h1>")
      assert n.valid?, n.errors.full_messages.inspect
    end

    test "status predicates" do
      n = MaquinaNewsletters::Newsletter.create!(subject: "x", body: "<h1>y</h1>")
      assert n.draft?
      assert_not n.approved?
    end

    test "approve! transitions draft to approved" do
      n = begin
        newsletters(:draft_newsletter)
      rescue
        MaquinaNewsletters::Newsletter.create!(subject: "x", body: "<h1>y</h1>")
      end
      n.approve!
      assert n.approved?
    end

    test "schedule! sets scheduled_at and batch_size" do
      n = MaquinaNewsletters::Newsletter.create!(subject: "x", body: "<h1>y</h1>")
      at = 1.day.from_now
      n.schedule!(at: at, batch_size: 50)
      assert n.scheduled?
      assert_equal 50, n.batch_size
      assert_in_delta at.to_f, n.scheduled_at.to_f, 1.0
    end

    test "unschedule! returns to approved" do
      n = MaquinaNewsletters::Newsletter.create!(subject: "x", body: "<h1>y</h1>")
      n.schedule!(at: 1.day.from_now, batch_size: 50)
      n.unschedule!
      assert n.approved?
      assert_nil n.scheduled_at
    end

    test "mark_sent! sets sent_at" do
      n = MaquinaNewsletters::Newsletter.create!(subject: "x", body: "<h1>y</h1>")
      n.start_sending!
      n.mark_sent!
      assert n.sent?
      assert n.sent_at.present?
    end

    test "resolved_recipients returns active user emails" do
      recipients = MaquinaNewsletters::Newsletter.new.resolved_recipients
      assert_includes recipients, "alice@example.com"
      assert_includes recipients, "bob@example.com"
      assert_includes recipients, "carol@example.com"
    end

    test "resolved_recipients excludes deleted-% users" do
      recipients = MaquinaNewsletters::Newsletter.new.resolved_recipients
      assert_not_includes recipients, "deleted-anon-12345@example.com"
    end

    test "resolved_recipients excludes emails in the denylist" do
      MaquinaNewsletters::ExcludedEmail.create!(email: "alice@example.com")
      recipients = MaquinaNewsletters::Newsletter.new.resolved_recipients
      assert_not_includes recipients, "alice@example.com"
      assert_includes recipients, "bob@example.com"
    end

    test "resolved_recipients returns downcased unique emails" do
      MaquinaNewsletters::ExcludedEmail.delete_all
      recipients = MaquinaNewsletters::Newsletter.new.resolved_recipients
      # All downcased
      assert_equal recipients, recipients.map(&:downcase)
      # All unique
      assert_equal recipients.uniq, recipients
    end
  end
end
