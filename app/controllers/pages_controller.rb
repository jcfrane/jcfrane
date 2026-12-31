class PagesController < ApplicationController
  before_action :cache_at_edge

  def home
    @page = Page.at("home")
    @posts = Post.published.newest_first.limit(3)
    @projects = Project.on_home_page.in_order
  end

  def about
    @page = Page.at("about")
  end
end
