xml.instruct!
xml.urlset xmlns: "http://www.sitemaps.org/schemas/sitemap/0.9" do
  [ root_url, blog_url, projects_url, about_url ].each do |address|
    xml.url { xml.loc address }
  end

  @posts.each do |post|
    xml.url do
      xml.loc post_url(post)
      xml.lastmod [ post.published_at, post.updated_at ].max.iso8601
    end
  end
end
