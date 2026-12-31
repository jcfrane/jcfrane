class Admin::SettingsController < Admin::BaseController
  before_action -> { @setting = Setting.current }

  def show
  end

  def update
    if @setting.update(params.expect(setting: %i[ site_name summary github_url email ]))
      redirect_to admin_settings_path, notice: "Saved. Visitors see the change within five minutes."
    else
      render :show, status: :unprocessable_entity
    end
  end
end
