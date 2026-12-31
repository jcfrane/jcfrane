# Shows unsaved text the way the public site will, inside the editor.
class Admin::PreviewsController < Admin::BaseController
  layout false

  def show
    @post = Post.new(params.expect(post: %i[ title body ]))
  end

  # The share image that a title would get.
  def share_image
    send_data ShareImage.for_title(params[:title].to_s).to_png, type: "image/png", disposition: "inline"
  end
end
