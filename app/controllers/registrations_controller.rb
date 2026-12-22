class RegistrationsController < ApplicationController
  include Authentication::UnauthenticatedAccess
  include Authentication::ViaMagicLink

  before_action :redirect_authenticated_user, only: [:new]

  rate_limit to: 10, within: 3.minutes, only: :create, with: lambda {
    flash[:error] = "عدد المحاولات كبير، يرجى المحاولة لاحقًا"
    redirect_to signup_path
  }

  def new; end

  def create
    @user = User.find_by(email: sign_up_params[:email])

    if valid_captcha?(model: @user)
      redirect_to_magic_link_verification(send_code)
    else
      flash.now[:error] = "فشل التحقق من الكابتشا"
      render :new, status: :unprocessable_content
    end
  end

  private

  # Someone who already has an account gets a sign-in code, and the page answers the same either way,
  # so it doesn't tell who is registered
  def send_code
    return @user.send_magic_link(purpose: :sign_in) if @user&.confirmed?

    user = @user || User.create(email: sign_up_params[:email])
    # The profile isn't complete yet, so set the flag without running profile validations
    user.update_column(:email_weekly, sign_up_params[:email_weekly] != "0")
    user.send_magic_link(purpose: :sign_up)
  end

  def sign_up_params
    params[:sign_up]
  end
end
