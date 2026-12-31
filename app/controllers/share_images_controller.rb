class ShareImagesController < ApplicationController
  # The address changes with the words on the picture, so it can be kept for long.
  before_action -> { expires_in 1.week, public: true }

  def site
    setting = Setting.current

    if setting.share_image.attached?
      uploaded = setting.share_image.variant(resize_to_fill: [ 1200, 630 ], format: :png)
      send_png uploaded.processed.download
    else
      send_png ShareImage.for_site(setting.summary).to_png
    end
  end

  def page
    raise ActiveRecord::RecordNotFound unless Page::DEFAULTS.key?(params[:key])

    send_png ShareImage.for_title(Page.at(params[:key]).heading).to_png
  end

  def post
    send_png ShareImage.for_title(Post.published.find_by!(slug: params[:slug]).title).to_png
  end

  private

  def send_png(data) = send_data(data, type: "image/png", disposition: "inline")
end
