class FollowsController < ApplicationController
  before_action :refuse_suspended_user, only: :create

  def create
    @followable = find_followable
    @follow = Current.user.follows_as_follower.create(followable: @followable)
    @following = @follow.persisted?

    respond_to do |format|
      format.turbo_stream
      format.html { redirect_back_or_to(root_path) }
    end
  end

  def destroy
    @followable = find_followable
    Current.user.follows_as_follower.find_by(followable: @followable)&.destroy
    @followable.reload
    @following = false

    respond_to do |format|
      format.turbo_stream { render :create }
      format.html { redirect_back_or_to(root_path) }
    end
  end

  private

  def find_followable
    if params[:followable_type] == "Tag"
      Tag.find_by!(slug: params[:slug])
    else
      User.friendly.find(params[:slug])
    end
  end
end
