require "rails_helper"

RSpec.describe "Editor API requests from other sites" do
  let(:user) { create(:user) }

  around do |example|
    original = ActionController::Base.allow_forgery_protection
    ActionController::Base.allow_forgery_protection = Api::ApiBaseController.allow_forgery_protection = true
    example.run
  ensure
    ActionController::Base.allow_forgery_protection = Api::ApiBaseController.allow_forgery_protection = original
  end

  before { authenticate_user(user) }

  def create_article(site)
    post "/api/articles", headers: { "Sec-Fetch-Site" => site }, as: :json
  end

  it "are refused" do
    expect { create_article("cross-site") }.not_to change(Article, :count)
    expect(response).to have_http_status(:unprocessable_content)
  end

  it "work from our own pages" do
    expect { create_article("same-origin") }.to change(Article, :count).by(1)
  end
end
