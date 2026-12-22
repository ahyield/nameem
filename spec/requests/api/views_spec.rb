require "rails_helper"

RSpec.describe "POST /api/views" do
  let(:article) { create(:article, :published) }

  def record_view(params)
    post api_views_path, params:, as: :json
  end

  it "records one view per visitor without signing in" do
    expect { record_view(viewable_type: "Article", viewable_id: article.id, visitor_id: "visitor-1") }
      .to change { article.reload.real_views_count }.by(1)
    expect(response).to have_http_status(:ok)

    expect { record_view(viewable_type: "Article", viewable_id: article.id, visitor_id: "visitor-1") }
      .not_to(change { article.reload.real_views_count })
  end

  it "counts different visitors separately" do
    record_view(viewable_type: "Article", viewable_id: article.id, visitor_id: "visitor-1")
    record_view(viewable_type: "Article", viewable_id: article.id, visitor_id: "visitor-2")

    expect(article.reload.real_views_count).to eq(2)
  end

  it "records profile views" do
    user = create(:user)

    expect { record_view(viewable_type: "User", viewable_id: user.id, visitor_id: "visitor-1") }
      .to change { user.reload.real_views_count }.by(1)
  end

  it "rejects types other than Article and User" do
    record_view(viewable_type: "Comment", viewable_id: create(:comment).id, visitor_id: "visitor-1")
    expect(response).to have_http_status(:unprocessable_entity)
  end

  it "rejects requests without a visitor id" do
    record_view(viewable_type: "Article", viewable_id: article.id)
    expect(response).to have_http_status(:unprocessable_entity)
  end

  it "responds with not found for an unknown record" do
    record_view(viewable_type: "Article", viewable_id: 0, visitor_id: "visitor-1")
    expect(response).to have_http_status(:not_found)
  end

  it "doesn't count views of a draft" do
    draft = create(:article, :draft)

    expect { record_view(viewable_type: "Article", viewable_id: draft.id, visitor_id: "visitor-1") }
      .not_to change(PageView, :count)
    expect(response).to have_http_status(:not_found)
  end

  it "stops counting new visitors from a network that sent too many today" do
    stub_const("PageView::NETWORK_DAILY_LIMIT", 2)
    2.times { |i| record_view(viewable_type: "Article", viewable_id: article.id, visitor_id: "visitor-#{i}") }

    expect { record_view(viewable_type: "Article", viewable_id: article.id, visitor_id: "one-more") }
      .not_to(change { article.reload.real_views_count })
    expect(response).to have_http_status(:too_many_requests)

    # Someone already counted is still recognized
    record_view(viewable_type: "Article", viewable_id: article.id, visitor_id: "visitor-1", read: true)
    expect(response).to have_http_status(:ok)
  end

  describe "reads" do
    it "marks the visitor's view as a read once" do
      record_view(viewable_type: "Article", viewable_id: article.id, visitor_id: "visitor-1")
      record_view(viewable_type: "Article", viewable_id: article.id, visitor_id: "visitor-1", read: true)

      view = PageView.find_by!(visitor_id: "visitor-1")
      expect(response).to have_http_status(:ok)
      expect(view.read_at).to be_present

      expect { record_view(viewable_type: "Article", viewable_id: article.id, visitor_id: "visitor-1", read: true) }
        .not_to(change { view.reload.read_at })
    end

    it "can't record a read without a view" do
      record_view(viewable_type: "Article", viewable_id: article.id, visitor_id: "stranger", read: true)

      expect(response).to have_http_status(:unprocessable_entity)
      expect(PageView.count).to eq(0)
    end
  end

  it "remembers the signed-in reader, so authors' own visits can be ignored" do
    reader = create(:user)
    authenticate_user(reader)

    record_view(viewable_type: "Article", viewable_id: article.id, visitor_id: "visitor-1")
    expect(PageView.find_by!(visitor_id: "visitor-1").user).to eq(reader)
  end
end
