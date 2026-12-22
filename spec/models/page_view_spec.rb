require "rails_helper"

RSpec.describe PageView do
  let(:user) { create(:user) }
  let(:article) { create(:article, :published, user: user) }

  describe "validations" do
    it "is valid with valid attributes" do
      page_view = build(:page_view, viewable: article)
      expect(page_view).to be_valid
    end

    it "enforces visitor_id uniqueness per viewable" do
      create(:page_view, viewable: article, visitor_id: "abc123")
      duplicate = build(:page_view, viewable: article, visitor_id: "abc123")
      expect(duplicate).not_to be_valid
    end

    it "allows the same visitor_id for different viewables" do
      another_article = create(:article, :published, user: user)
      create(:page_view, viewable: article, visitor_id: "abc123")
      different_viewable = build(:page_view, viewable: another_article, visitor_id: "abc123")
      expect(different_viewable).to be_valid
    end
  end

  describe ".network_for" do
    it "treats an IPv6 /64 as one network and never contains the address" do
      home = described_class.network_for("2001:db8:1:2::1")

      expect(described_class.network_for("2001:db8:1:2:ffff::9")).to eq(home)
      expect(described_class.network_for("2001:db8:1:3::1")).not_to eq(home)
      expect(home).to match(/\A\h{64}\z/)
    end

    it "tells IPv4 addresses apart" do
      expect(described_class.network_for("192.0.2.1")).not_to eq(described_class.network_for("192.0.2.2"))
    end
  end

  describe "counter cache" do
    it "increments real_views_count on the article" do
      expect do
        create(:page_view, viewable: article)
      end.to change { article.reload.real_views_count }.by(1)
    end

    it "increments real_views_count on the user" do
      expect do
        create(:page_view, viewable: user)
      end.to change { user.reload.real_views_count }.by(1)
    end
  end

  describe "associations" do
    it "belongs to viewable" do
      page_view = create(:page_view, viewable: article)
      expect(page_view.viewable).to eq(article)
    end
  end
end
