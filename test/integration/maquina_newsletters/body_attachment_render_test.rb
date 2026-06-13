# frozen_string_literal: true

require "test_helper"

module MaquinaNewsletters
  class BodyAttachmentRenderTest < ActionDispatch::IntegrationTest
    setup do
      @auth = { "HTTP_AUTHORIZATION" => ActionController::HttpAuthentication::Basic.encode_credentials("test", "test") }
    end

    test "show renders a body containing an Active Storage image attachment" do
      blob = ActiveStorage::Blob.create_and_upload!(
        io: File.open(Rails.root.join("../fixtures/files/pixel.png")),
        filename: "pixel.png", content_type: "image/png"
      )
      n = ::MaquinaNewsletters::Newsletter.create!(subject: "With image",
            body: %(<div>Hello</div><action-text-attachment sgid="#{blob.attachable_sgid}"></action-text-attachment>))
      get "/backstage/newsletters/newsletters/#{n.id}", headers: @auth
      assert_response :success
    end
  end
end
