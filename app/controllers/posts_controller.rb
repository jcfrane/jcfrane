class PostsController < ApplicationController
  before_action :cache_at_edge

  def index
    @page = Page.at("blog")
    @topics = Post.topics
    @topic = params[:topic] if @topics.include?(params[:topic])
    posts = Post.published.newest_first
    posts = posts.tagged(@topic) if @topic
    @posts_by_year = posts.group_by { |post| post.published_at.year }
  end

  def show
    @post = Post.published.find_by!(slug: params[:slug])
  end

  def feed
    @posts = Post.published.newest_first.limit(20)
  end
end
