require "rails_helper"

RSpec.describe "What pages may embed" do
  it "is limited to the players and widgets we use" do
    get login_path
    policy = response.headers["Content-Security-Policy"]

    expect(policy).to include("frame-src 'self' https://www.youtube.com", "https://challenges.cloudflare.com")
    expect(policy).to include("frame-ancestors 'self'", "object-src 'none'", "base-uri 'self'")
  end
end
