require "rails_helper"

RSpec.describe "Sharing a draft" do
  let(:author) { create(:user) }
  let(:reader) { create(:user) }
  let(:draft) { create(:article, :draft, user: author, title: "مسودة للمراجعة") }

  def draft_path(article = draft, key: article.draft_key)
    user_article_path(slug: author, uuid: article.permalink_param, draft: key)
  end

  describe "the drafts list" do
    before { draft }

    it "is only for its author" do
      authenticate_user(reader)
      get user_drafts_path(slug: author), as: :turbo_stream

      expect(response).to have_http_status(:not_found)
      expect(response.body).not_to include("مسودة للمراجعة")
    end

    it "shows the author their drafts" do
      authenticate_user(author)
      get user_drafts_path(slug: author), as: :turbo_stream

      expect(response.body).to include("مسودة للمراجعة")
    end
  end

  describe "the draft link" do
    it "opens the draft for anyone who has it, signed in or not" do
      get draft_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("مسودة للمراجعة")

      authenticate_user(reader)
      get draft_path
      expect(response).to have_http_status(:ok)
    end

    it "offers readers nothing to like, comment on, save or report" do
      authenticate_user(reader)
      get draft_path

      expect(response.body).not_to include(user_like_article_path(slug: author, uuid: draft))
      expect(response.body).not_to include(user_bookmark_article_path(slug: author, uuid: draft))
      expect(response.body).not_to include('id="comment_form"')
      expect(response.body).not_to include('data-report-type-param="Article"')
    end

    it "is what the author's share button copies" do
      authenticate_user(author)
      get user_article_path(slug: author, uuid: draft.permalink_param)

      expect(response.body).to include("نسخ رابط المسودة", CGI.escape(draft.draft_key))
      expect(response.body).not_to include("https://x.com/intent/tweet")
    end

    it "is needed: the address alone, a wrong key or another draft's key don't open it" do
      other = create(:article, :draft, user: author)

      [nil, "wrong", other.draft_key].each do |key|
        get draft_path(key:)
        expect(response).to have_http_status(:not_found)
      end

      get user_article_path(slug: author, uuid: draft.uuid)
      expect(response).to have_http_status(:not_found)
    end

    it "keeps working once the article is published" do
      link = draft_path
      draft.update!(published: true)

      get link
      expect(response).to have_http_status(:ok)
    end
  end

  describe "interacting with a draft" do
    before { authenticate_user(reader) }

    it "refuses likes, bookmarks and comments" do
      post user_like_article_path(slug: author, uuid: draft), as: :turbo_stream
      expect(response).to have_http_status(:not_found)

      post user_bookmark_article_path(slug: author, uuid: draft), as: :turbo_stream
      expect(response).to have_http_status(:not_found)

      post user_article_comments_path(slug: author, uuid: draft), params: { comment: { body: "تعليق" } }, as: :turbo_stream
      expect(response).to have_http_status(:not_found)

      expect(ArticleLike.count + Bookmark.count + Comment.count + Notification.count).to eq(0)
    end

    it "refuses likes on comments left before it was unpublished" do
      comment = create(:comment, article: draft, user: author)

      post user_like_comment_path(slug: author, uuid: draft, id: comment), as: :turbo_stream
      expect(response).to have_http_status(:not_found)
      expect(CommentLike.count).to eq(0)
    end

    it "lets a reader take back a like after the article is unpublished" do
      create(:article_like, article: draft, user: reader)

      expect { delete user_unlike_article_path(slug: author, uuid: draft), as: :turbo_stream }
        .to change(ArticleLike, :count).by(-1)
    end
  end
end
