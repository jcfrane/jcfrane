class Admin::SessionsController < Admin::BaseController
  skip_before_action :require_sign_in, only: %i[ new create ]
  rate_limit to: 10, within: 3.minutes, only: :create, with: -> {
    redirect_to admin_sign_in_path, alert: "Too many tries. Wait three minutes, then try again."
  }

  def new
    redirect_to admin_posts_path if current_session
  end

  def create
    if (user = User.authenticate_by(email: params[:email].to_s, password: params[:password].to_s))
      reset_session
      cookies.signed[:cms_session] = {
        value: user.sessions.create!.id, expires: Session::LIFETIME, path: "/admin",
        httponly: true, same_site: :lax, secure: Rails.env.production?
      }
      redirect_to admin_posts_path
    else
      redirect_to admin_sign_in_path, alert: "That email and password don’t match."
    end
  end

  def destroy
    current_session.destroy
    cookies.delete(:cms_session, path: "/admin")
    reset_session
    redirect_to admin_sign_in_path, notice: "You’re signed out."
  end
end
