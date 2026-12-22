require "rails_helper"

RSpec.describe "Coming back after a long time" do
  let(:user) { create(:user) }

  it "asks a reader to sign in again once their session has expired" do
    authenticate_user(user)
    get notifications_path
    expect(response).to have_http_status(:ok)

    user.sessions.update_all(updated_at: 91.days.ago)
    get notifications_path
    expect(response).to redirect_to(login_path)
  end

  it "shows the public homepage again instead of the feed" do
    authenticate_user(user)
    get "/"
    expect(controller).to be_a(FeedController)

    user.sessions.update_all(updated_at: 91.days.ago)
    get "/"
    expect(controller).to be_a(HomeController)
  end
end
