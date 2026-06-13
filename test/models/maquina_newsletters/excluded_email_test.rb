# frozen_string_literal: true

require "test_helper"

module MaquinaNewsletters
  class ExcludedEmailTest < ActiveSupport::TestCase
    setup do
      MaquinaNewsletters::ExcludedEmail.delete_all
    end

    test "is valid with a lowercase email" do
      assert MaquinaNewsletters::ExcludedEmail.new(email: "foo@bar.com").valid?
    end

    test "normalizes email to lowercase before validation" do
      record = MaquinaNewsletters::ExcludedEmail.create!(email: "  Foo@BAR.com  ")
      assert_equal "foo@bar.com", record.email
    end

    test "rejects invalid email format" do
      record = MaquinaNewsletters::ExcludedEmail.new(email: "not-an-email")
      assert_not record.valid?
      assert_includes record.errors[:email], "is invalid"
    end

    test "rejects blank email" do
      record = MaquinaNewsletters::ExcludedEmail.new(email: "")
      assert_not record.valid?
      assert_includes record.errors[:email], "can't be blank"
    end

    test "enforces case-insensitive uniqueness" do
      MaquinaNewsletters::ExcludedEmail.create!(email: "foo@bar.com")
      duplicate = MaquinaNewsletters::ExcludedEmail.new(email: "FOO@BAR.COM")
      assert_not duplicate.valid?
      assert_includes duplicate.errors[:email], "has already been taken"
    end
  end
end
