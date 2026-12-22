class PageView < ApplicationRecord
  # New visitors counted per page from one network in a day. Homes, offices and mobile carriers share an
  # address, so it leaves room for them; it only stops one place inventing visitors.
  NETWORK_DAILY_LIMIT = 30

  # Who a view counts as: the signed-in reader, or else everyone on one network. Visitor ids come from the
  # browser, so they only tell people apart on views recorded before networks were.
  PERSON = "COALESCE(CONCAT('user:', page_views.user_id), CONCAT('network:', page_views.network), page_views.visitor_id)".freeze

  belongs_to :viewable, polymorphic: true, counter_cache: :real_views_count
  belongs_to :user, optional: true # the signed-in reader, when known

  validates :visitor_id, uniqueness: { scope: %i[viewable_type viewable_id] }, length: { maximum: 255 }
  validate :network_is_under_daily_limit, on: :create, if: :network?

  # One row per person and page: when they last opened it and last read it
  scope :by_person, lambda {
    group("page_views.viewable_id", PERSON)
      .select("page_views.viewable_id, MAX(page_views.created_at) AS opened_at, MAX(page_views.read_at) AS read_at")
  }

  # A keyed hash that groups views from one network without storing anyone's address. IPv6 homes get a
  # whole /64, so that's what counts as one network.
  def self.network_for(ip)
    address = IPAddr.new(ip)
    address = address.mask(64) if address.ipv6?
    OpenSSL::HMAC.hexdigest("SHA256", Rails.application.key_generator.generate_key("page view networks"), address.to_s)
  end

  private

  def network_is_under_daily_limit
    today = self.class.where(viewable:, network:, created_at: 1.day.ago..).count
    errors.add(:network, :too_many) if today >= NETWORK_DAILY_LIMIT
  end
end
