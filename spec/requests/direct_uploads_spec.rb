require "rails_helper"

RSpec.describe "Uploading images from the editor" do
  let(:user) { create(:user) }

  def upload(**attributes)
    blob = { filename: "photo.png", byte_size: 63, checksum: "rL0Y20zC+Fzt72VPzMSk2A==", content_type: "image/png" }
    post "/rails/active_storage/direct_uploads", params: { blob: blob.merge(attributes) }, as: :json
  end

  it "needs a signed-in writer" do
    expect { upload }.not_to change(ActiveStorage::Blob, :count)
    expect(response).to have_http_status(:unauthorized)
  end

  it "is closed to suspended writers" do
    authenticate_user(create(:user, :suspended))

    expect { upload }.not_to change(ActiveStorage::Blob, :count)
    expect(response).to have_http_status(:forbidden)
  end

  context "when signed in" do
    before { authenticate_user(user) }

    it "returns where to send the file" do
      expect { upload }.to change(ActiveStorage::Blob, :count).by(1)

      expect(response).to have_http_status(:ok)
      expect(json).to include("signed_id", "direct_upload")
    end

    it "refuses files over the size limit" do
      expect { upload(byte_size: 16.megabytes) }.not_to change(ActiveStorage::Blob, :count)
      expect(response).to have_http_status(:content_too_large)
    end

    it "refuses anything but images" do
      expect { upload(filename: "page.html", content_type: "text/html") }.not_to change(ActiveStorage::Blob, :count)
      expect(response).to have_http_status(:unsupported_media_type)
    end
  end
end
