class Admin::PagesController < Admin::BaseController
  before_action :set_page, only: %i[ edit update ]

  def index
    redirect_to edit_admin_page_path("home")
  end

  def edit
  end

  def update
    if @page.update(page_params)
      redirect_to edit_admin_page_path(@page), notice: "Saved. Visitors see the change within five minutes."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def set_page
    raise ActiveRecord::RecordNotFound unless Page::DEFAULTS.key?(params[:key])

    @page = Page.at(params[:key])
  end

  def page_params
    params.expect(page: %i[
      heading introduction away_from_keyboard server_tools browser_tools phone_tools
      photo photo_description search_title summary
    ])
  end
end
