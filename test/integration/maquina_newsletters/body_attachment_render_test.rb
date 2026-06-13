# frozen_string_literal: true

require "test_helper"

module MaquinaNewsletters
  class BodyAttachmentRenderTest < ActionDispatch::IntegrationTest
    setup do
      @auth = { "HTTP_AUTHORIZATION" => ActionController::HttpAuthentication::Basic.encode_credentials("test", "test") }
    end

    test "show renders a body image attachment with the request host, not example.org" do
      blob = ActiveStorage::Blob.create_and_upload!(
        io: File.open(Rails.root.join("../fixtures/files/pixel.png")),
        filename: "pixel.png", content_type: "image/png"
      )
      n = ::MaquinaNewsletters::Newsletter.create!(subject: "With image",
            body: %(<div>Hello</div><action-text-attachment sgid="#{blob.attachable_sgid}"></action-text-attachment>))

      get "/backstage/newsletters/newsletters/#{n.id}", headers: @auth, env: { "HTTP_HOST" => "newsletters.test" }

      assert_response :success
      assert_match %r{<img[^>]+src="http://newsletters\.test/rails/active_storage}, response.body
      assert_no_match(/example\.org/, response.body)
    end
  end
end
