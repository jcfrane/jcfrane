# The files search engines ask for.
class SearchEnginesController < ApplicationController
  before_action :cache_at_edge

  def robots
    render plain: "User-agent: *\nDisallow: /admin\n\nSitemap: #{sitemap_url}\n"
  end

  def sitemap
    @posts = Post.published.newest_first
  end
end
