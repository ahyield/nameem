class ArticlePolicy < ApplicationPolicy
  def create?
    user.present? && user.confirmed?
  end

  def update?
    user.present? && (record.user == user || user.editor? || user.admin?)
  end

  def edit?
    update?
  end

  def destroy?
    update?
  end

  # Likes, comments and bookmarks wait until the article is published, even for readers with the draft link
  def interact?
    record.published?
  end

  def show?
    if record.draft?
      edit?
    else
      true
    end
  end
end
