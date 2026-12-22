class UsersController < ApplicationController
  STATS_SORTS = {
    "date"     => :published_at,
    "views"    => :real_views_count,
    "likes"    => :likes_count,
    "comments" => :comments_count
  }.freeze

  skip_before_action :require_authentication, only: %i[show articles article followers following]
  before_action :resume_session, only: %i[show articles article followers following]

  def show
    @user = User.friendly.find(params[:slug])
  end

  def article
    @user = User.friendly.find(params[:slug])
    @article = find_article
    return if performed?

    @liked = Current.user&.article_likes&.exists?(article: @article)
    @bookmarked = Current.user&.bookmarks&.exists?(article: @article)
    @comments = @article.comments.top_level.newest_first
                        .includes(:user, :rich_text_body, :comment_likes, :mentioned_user,
                                  replies: %i[user rich_text_body comment_likes mentioned_user])

    @related_articles = RelatedArticles.for(@article, limit: 3)
    # The author's articles readers engaged with most, rather than just the latest
    @author_articles = @user.articles.published.where.not(id: @article.id)
                            .includes(images_attachments: :blob)
                            .order(Arel.sql("likes_count * 3 + comments_count * 5 + real_views_count DESC, published_at DESC"))
                            .limit(3)
                            .includes(:tags, images_attachments: :blob)

    load_engagement if policy(@article).edit?

    respond_to do |format|
      format.html
      format.json { render json: @article }
    end
  end

  def articles
    @user = User.friendly.find(params[:slug])
    @pagy, @articles = pagy(@user.articles.published.order(published_at: :desc))

    respond_to do |format|
      format.html { redirect_to user_path(@user) } # the list lives on the profile
      format.turbo_stream
    end
  end

  def drafts
    @user = User.friendly.find(params[:slug])
    authorize @user, :drafts?

    @pagy, @articles = pagy(@user.articles.drafts.order(updated_at: :desc))

    respond_to do |format|
      format.html { redirect_to user_path(@user) } # the list lives on the profile
      format.turbo_stream
    end
  end

  def stats
    @user = User.friendly.find(params[:slug])
    authorize @user, :stats?

    articles = @user.articles.published
    article_ids = articles.ids

    @sort = STATS_SORTS.key?(params[:sort]) ? params[:sort] : "date"
    @direction = params[:direction] == "asc" ? :asc : :desc
    @articles = articles.reorder(STATS_SORTS[@sort] => @direction, :id => :desc)

    @total_views = articles.sum(:real_views_count)
    @total_likes = articles.sum(:likes_count)
    @total_comments = articles.sum(:comments_count)
    @profile_views = @user.real_views_count
    @max_views = articles.maximum(:real_views_count).to_i
    @top_article = articles.where(real_views_count: @max_views).reorder(published_at: :desc).first if @max_views.positive?

    week_ago = 1.week.ago
    @this_week = {
      views:    PageView.where(viewable_type: "Article", viewable_id: article_ids).where(created_at: week_ago..).count,
      profile:  PageView.where(viewable: @user).where(created_at: week_ago..).count,
      likes:    ArticleLike.where(article_id: article_ids).where(created_at: week_ago..).count,
      comments: Comment.where(article_id: article_ids).where(created_at: week_ago..).count
    }

    @daily_readers = daily_readers(article_ids, days: 30)
  end

  def bookmarks
    @user = User.friendly.find(params[:slug])
    authorize @user, :bookmarks?

    @pagy, @articles = pagy(
      @user.bookmarked_articles.published.order("bookmarks.created_at DESC")
    )
  end

  def followers
    @user = User.friendly.find(params[:slug])
    @pagy, @followers = pagy(@user.followers)
  end

  def following
    @user = User.friendly.find(params[:slug])
    @following_users = @user.following_users
    @following_tags = @user.following_tags
  end

  def destroy
    @user = User.friendly.find(params[:slug])
    @article = @user.articles.find_by!(uuid: params[:uuid])
    authorize @article, :destroy?

    @article.destroy

    # From the profile's list the article just leaves the list, so the reader stays on the tab they were on
    if params[:from] == "list" && request.format.turbo_stream?
      render turbo_stream: turbo_stream.remove(@article)
    else
      redirect_to user_path(@user), status: :see_other
    end
  end

  private

  # Who liked and commented, for the author's analytics
  def load_engagement
    @likers = @article.article_likes
                      .includes(user: { avatar_attachment: :blob })
                      .order(created_at: :desc)
                      .map(&:user)
    @commenters = User.where(id: @article.comments.select(:user_id))
                      .includes(avatar_attachment: :blob)
  end

  # The article at this address, or a 404 or a redirect to its current address
  def find_article
    article = @user.articles.at_link(params[:uuid])
    return render_not_found unless article

    # A draft also opens for anyone its author gave the draft link to
    authorize article, :show? unless article.draft_key?(params[:draft])
    noindex! if article.draft?
    redirect_to(helpers.article_link(article), status: :moved_permanently) if moved?(article)
    article
  end

  # Published articles live at one address; older UUID links and changed slugs point readers there
  def moved?(article)
    !request.format.json? && article.published? && params[:uuid] != article.permalink_param
  end

  # New unique readers per day (a page view is recorded once per visitor), oldest first
  def daily_readers(article_ids, days:)
    start = (days - 1).days.ago.to_date
    counts = PageView.where(viewable_type: "Article", viewable_id: article_ids)
                     .where(created_at: start.beginning_of_day..)
                     .group("DATE(created_at)")
                     .count
                     .transform_keys(&:to_date)

    (start..Date.current).map { |date| [date, counts.fetch(date, 0)] }
  end
end
