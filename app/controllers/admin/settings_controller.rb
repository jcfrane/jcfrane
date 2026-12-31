class Admin::SettingsController < Admin::BaseController
  before_action -> { @setting = Setting.current }

  def show
  end

  def update
    if @setting.update(setting_params)
      redirect_to admin_settings_path, notice: "Saved. Visitors see the change within five minutes."
    else
      render :show, status: :unprocessable_entity
    end
  end

  private

  def setting_params
    params.expect(setting: %i[
      site_name summary github_url email x_username share_image google_verification listed_in_search
    ])
  end
end
