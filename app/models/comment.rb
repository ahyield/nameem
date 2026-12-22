class Comment < ApplicationRecord
  belongs_to :article, counter_cache: :comments_count
  belongs_to :user
  belongs_to :parent, class_name: "Comment", optional: true, counter_cache: :replies_count
  belongs_to :mentioned_user, class_name: "User", optional: true

  has_many :replies, class_name: "Comment", foreign_key: :parent_id, inverse_of: :parent, dependent: :destroy
  has_many :comment_likes, dependent: :destroy
  has_many :notifications, as: :notifiable, dependent: :destroy
  # Reports outlive the content so moderators keep the evidence
  has_many :reports, as: :reportable, dependent: nil

  has_rich_text :body

  validates :body, presence: true
  validate :parent_is_on_the_same_article, if: :parent_id_changed?

  scope :top_level, -> { where(parent_id: nil) }
  scope :newest_first, -> { order(created_at: :desc) }
  scope :oldest_first, -> { order(created_at: :asc) }

  after_create :notify_author

  private

  # Otherwise a reply could show up on another article, even one with its comments closed
  def parent_is_on_the_same_article
    errors.add(:parent, :invalid) if parent_id.present? && parent&.article_id != article_id
  end

  def notify_author
    if parent_id.nil?
      # Top-level comment: notify article author
      return if user == article.user

      Notification.create!(
        recipient:  article.user,
        actor:      user,
        notifiable: self,
        action:     :commented
      )
    elsif mentioned_user.present?
      # Reply-to-reply (collapsed): notify mentioned user
      return if user == mentioned_user

      Notification.create!(
        recipient:  mentioned_user,
        actor:      user,
        notifiable: self,
        action:     :replied
      )
    else
      # Direct reply to top-level: notify parent comment author
      return if user == parent.user

      Notification.create!(
        recipient:  parent.user,
        actor:      user,
        notifiable: self,
        action:     :replied
      )
    end
  end
end
