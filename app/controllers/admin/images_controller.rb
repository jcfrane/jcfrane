class Admin::ImagesController < Admin::BaseController
  def create
    image = Image.new(file: params[:file])

    if image.save
      render json: { url: image_path(image) }, status: :created
    else
      render json: { error: "The picture #{image.errors.first.message}." }, status: :unprocessable_entity
    end
  end
end
