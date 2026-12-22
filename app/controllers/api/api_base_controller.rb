module Api
  class ApiBaseController < ActionController::API
    include ActionController::Helpers
    include ActionController::Cookies
    include ActionController::RequestForgeryProtection
    include Authentication
    include Pundit::Authorization
    include SuspensionGuard

    # Requests are signed in by cookie, so they have to come from our own pages
    protect_from_forgery with: :exception, using: :header_or_legacy_token
    # Rails applies the environment's setting (off in specs) only to ActionController::Base
    self.allow_forgery_protection = ActionController::Base.allow_forgery_protection

    rescue_from ActiveRecord::RecordNotFound, with: :render_not_found
    rescue_from ActiveRecord::RecordInvalid, with: :render_unprocessable
    rescue_from Pundit::NotAuthorizedError, with: :render_forbidden

    private

    def redirect_to_login
      render json: { error: "unauthorized" }, status: :unauthorized
    end

    def render_not_found
      render json: { error: "not_found" }, status: :not_found
    end

    def render_unprocessable(exception)
      render json: { error: exception.message }, status: :unprocessable_content
    end

    def render_forbidden
      render json: { error: "forbidden" }, status: :forbidden
    end
  end
end
