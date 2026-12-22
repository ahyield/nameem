class MagicLink < ApplicationRecord
  belongs_to :user

  enum :purpose, { sign_in: 0, sign_up: 1, confirm_email: 2 }

  scope :active, -> { where("expires_at > ?", Time.current) }
  scope :stale, -> { where(expires_at: ..Time.current) }

  before_validation :set_code, on: :create
  before_validation :set_email, on: :create
  before_validation :set_expires_at, on: :create

  # Uses up the code sent to this address. Someone else trying it changes nothing.
  def self.consume(code, email:)
    sanitized = Code.sanitize(code.to_s)
    link = active.where(email:).detect { |candidate| candidate.code?(sanitized) }
    return nil unless link

    link.destroy
    link
  end

  # Stored encrypted, so reading the database isn't enough to sign in as someone
  def code
    Code.decrypt(self[:code])
  end

  def code=(value)
    self[:code] = Code.encrypt(value)
  end

  def code?(value)
    code.present? && ActiveSupport::SecurityUtils.secure_compare(code, value)
  end

  private

  def set_code
    self.code = Code.generate
  end

  def set_email
    self.email ||= user&.email
  end

  def set_expires_at
    self.expires_at ||= 15.minutes.from_now
  end
end
