require "rails_helper"

RSpec.describe Session do
  describe "associations" do
    it "belongs to a user" do
      session = create(:session)
      expect(session.user).to be_a(User)
    end
  end

  describe "creation" do
    it "stores ip_address and user_agent" do
      session = create(:session, ip_address: "192.168.1.1", user_agent: "Mozilla/5.0")
      expect(session.ip_address).to eq("192.168.1.1")
      expect(session.user_agent).to eq("Mozilla/5.0")
    end
  end

  describe "expiry" do
    it "ends after 90 days without a visit" do
      session = create(:session, updated_at: 91.days.ago)
      recent = create(:session, updated_at: 89.days.ago)

      expect(described_class.for_token(session.signed_id)).to be_nil
      expect(described_class.for_token(recent.signed_id)).to eq(recent)
    end

    it "starts over with a visit, recorded at most once a day" do
      session = create(:session, updated_at: 2.days.ago)
      session.seen!
      expect(session.updated_at).to be_within(5.seconds).of(Time.current)

      expect { session.seen! }.not_to(change(session, :updated_at))
    end
  end

  describe "signed_id" do
    it "can be found via find_signed round-trip" do
      session = create(:session)
      token = session.signed_id
      found = described_class.find_signed(token)
      expect(found).to eq(session)
    end

    it "returns nil for tampered tokens" do
      expect(described_class.find_signed("tampered-token")).to be_nil
    end
  end
end
