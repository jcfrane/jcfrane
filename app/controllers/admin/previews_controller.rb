# Shows unsaved text the way the public site will, inside the editor.
class Admin::PreviewsController < Admin::BaseController
  layout false

  def show
    @post = Post.new(params.expect(post: %i[ title body ]))
  end
end
