class Session < ApplicationRecord
  # A device stays signed in as long as it visits within this time
  IDLE_LIMIT = 90.days

  belongs_to :user

  scope :active, -> { where(updated_at: IDLE_LIMIT.ago..) }

  # The session a cookie's token belongs to, unless it has expired
  def self.for_token(token)
    active.find_signed(token)
  end

  # Records the visit, at most once a day to keep reads cheap
  def seen!
    touch if updated_at < 1.day.ago
  end
end
