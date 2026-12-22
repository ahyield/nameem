module Sessions
  class MagicLinksController < ApplicationController
    include Authentication::UnauthenticatedAccess
    include Authentication::ViaMagicLink

    before_action :ensure_pending_authentication_exists

    rate_limit to: 10, within: 15.minutes, only: :create, with: lambda {
      flash.now[:error] = "عدد المحاولات كبير، يرجى المحاولة لاحقًا"
      render :show, status: :too_many_requests
    }

    def show; end

    def create
      magic_link = MagicLink.consume(params[:code], email: email_address_pending_authentication)
      return reject_code("الرمز غير صحيح أو منتهي الصلاحية") if magic_link.nil?

      case magic_link.purpose
      when "sign_up"
        finish_with(magic_link.user, new_signups_completion_path)
      when "confirm_email"
        confirm_email(magic_link)
      else # sign_in
        finish_with(magic_link.user, root_path)
      end
    end

    private

    # Moves the account to the address the code was sent to, and tells the old address
    def confirm_email(magic_link)
      user = magic_link.user
      old_email = user.email

      if user.update(email: magic_link.email, confirmed: true)
        AccountMailer.email_changed(user, old_email:).deliver_later unless old_email == user.email
        finish_with(user, root_path, notice: "تم تأكيد بريدك الإلكتروني")
      else
        reject_code(user.errors.full_messages.to_sentence)
      end
    end

    def finish_with(user, path, **)
      cookies.delete(:pending_authentication_token)
      start_new_session_for(user) unless Current.user == user
      redirect_to(path, **)
    end

    def reject_code(message)
      flash.now[:error] = message
      render :show, status: :unprocessable_content
    end

    def ensure_pending_authentication_exists
      redirect_to login_path if email_address_pending_authentication.blank?
    end
  end
end
