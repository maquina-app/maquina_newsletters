# frozen_string_literal: true

require "test_helper"

module MaquinaNewsletters
  class ApplicationMailerTest < ActionMailer::TestCase
    test "inherits from the host's ApplicationMailer" do
      assert_operator MaquinaNewsletters::ApplicationMailer, :<, ::ApplicationMailer
    end

    test "is a mailer" do
      assert_includes MaquinaNewsletters::ApplicationMailer.ancestors, ActionMailer::Base
    end

    test "the host's ApplicationMailer has a default from configured" do
      # The engine relies on the host setting a default from. This test ensures
      # the dummy app's ApplicationMailer is configured.
      assert ::ApplicationMailer.default_params[:from].present?,
             "Host's ::ApplicationMailer must have default from: configured"
    end
  end
end
