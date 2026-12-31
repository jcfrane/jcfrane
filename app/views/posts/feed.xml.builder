xml.instruct!
xml.feed xmlns: "http://www.w3.org/2005/Atom", "xml:lang": "en" do
  xml.id root_url
  xml.title site.site_name
  xml.subtitle site.summary
  xml.link href: root_url
  xml.link rel: "self", href: feed_url
  xml.updated (@posts.first&.published_at || Time.zone.at(0)).iso8601
  xml.author { xml.name "JC Frane" }

  @posts.each do |post|
    xml.entry do
      xml.id post_url(post)
      xml.title post.title
      xml.link href: post_url(post)
      xml.published post.published_at.iso8601
      xml.updated [ post.published_at, post.updated_at ].max.iso8601
      post.tags.each { |tag| xml.category term: tag }
      xml.summary post.summary_or_excerpt
      xml.content Markdown.new(post.body).to_html(base_url: root_url), type: "html"
    end
  end
end
