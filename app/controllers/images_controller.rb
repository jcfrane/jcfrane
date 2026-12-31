class ImagesController < ApplicationController
  before_action :cache_at_edge

  def show
    redirect_to rails_storage_proxy_path(Image.find(params[:id]).display_file)
  end
end
