# Uploads from the article editor. Active Storage's own endpoint takes files from anyone, so this one stands
# in for it (see config/routes.rb) and accepts only images, from signed-in writers.
class DirectUploadsController < ActiveStorage::DirectUploadsController
  include Authentication
  include SuspensionGuard

  MAX_BYTES = 15.megabytes
  # What the editor's image picker accepts (ACCEPTED_TYPES in app/javascript/lib/image_prepare.js)
  CONTENT_TYPES = %w[image/jpeg image/png image/webp image/gif].freeze

  before_action :refuse_suspended_user
  before_action :check_file

  rate_limit to: 60, within: 1.hour, by: -> { Current.user.id }, with: -> { head :too_many_requests }

  private

  # The storage service enforces the declared size: it's signed into the upload URL
  def check_file
    if blob_args[:byte_size].to_i > MAX_BYTES
      head :content_too_large
    elsif CONTENT_TYPES.exclude?(blob_args[:content_type])
      head :unsupported_media_type
    end
  end

  # The editor's upload request expects a status, not a page
  def redirect_to_login
    head :unauthorized
  end
end
