class Admin::BaseController < ApplicationController
  layout "admin"

  before_action :require_sign_in
  before_action :keep_private

  private

  def require_sign_in
    redirect_to admin_sign_in_path unless current_session
  end

  def current_session
    @current_session ||= Session.active.find_by(id: cookies.signed[:cms_session]) if cookies.signed[:cms_session]
  end

  def keep_private
    response.headers["cache-control"] = "no-store"
    response.headers["x-robots-tag"] = "noindex"
  end
end
