module Settings
  class SecurityController < ApplicationController
    include Authentication::ViaMagicLink

    rate_limit to: 10, within: 1.hour, by: -> { current_user.id }, only: :update, with: lambda {
      redirect_to settings_security_path, flash: { error: "عدد المحاولات كبير، يرجى المحاولة لاحقًا" }
    }

    def edit
      @user = current_user
    end

    # The account keeps its address until the code sent to the new one is entered
    # (see Sessions::MagicLinksController), so a typo can't lock anyone out
    def update
      @user = current_user
      new_email = User.normalize_value_for(:email, user_params[:email].to_s)
      return head :ok if @user.email == new_email && @user.confirmed?

      if (error = email_error(new_email))
        flash.now[:error] = error
        render :edit, status: :unprocessable_content
      else
        magic_link = @user.send_magic_link(purpose: :confirm_email, email: new_email)
        redirect_to_magic_link_verification(magic_link)
      end
    end

    private

    def email_error(email)
      if !email.match?(URI::MailTo::EMAIL_REGEXP)
        "البريد الإلكتروني غير صالح"
      elsif User.where.not(id: @user.id).exists?(email:)
        "هذا المستخدم موجود بالفعل"
      end
    end

    def user_params
      params.expect(user: [:email])
    end
  end
end
