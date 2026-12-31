class Admin::PostsController < Admin::BaseController
  before_action :set_post, only: %i[ edit update destroy ]

  def index
    @posts = Post.order(Arel.sql("published, published_at DESC NULLS FIRST, id DESC"))
  end

  def new
    @post = Post.new
  end

  def create
    @post = Post.new(post_params)
    save_post(:new)
  end

  def edit
  end

  def update
    @post.assign_attributes(post_params)
    save_post(:edit)
  end

  def destroy
    @post.destroy!
    redirect_to admin_posts_path, notice: "Post deleted."
  end

  private

  def set_post
    @post = Post.find_by!(slug: params[:slug])
  end

  def save_post(template)
    if @post.save
      redirect_to edit_admin_post_path(@post), notice: saved_message
    else
      # Keep showing the state the post is in, not the one that failed to save.
      @post.published = @post.published_in_database || false
      render template, status: :unprocessable_entity
    end
  end

  def saved_message
    return "Draft saved." if @post.status == :draft
    return "Saved. The post goes public on #{helpers.long_date(@post.published_at)}." if @post.status == :scheduled

    @post.saved_change_to_published? ? "Published. Visitors see it within five minutes." : "Saved. Visitors see the change within five minutes."
  end

  def post_params
    params.expect(post: %i[ title slug summary body tag_list published published_at ])
  end
end
