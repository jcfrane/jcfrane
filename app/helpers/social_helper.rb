# What Google, Facebook, X and others read about a page.
module SocialHelper
  def share_title = content_for(:title).presence || site.site_name

  # The page without filters such as ?topic=Rails, so search engines count it once.
  def canonical_url = request.base_url + request.path

  def share_image_url
    content_for(:share_image).presence || site_share_image_url(v: site.updated_at.to_i)
  end

  # The words on the picture are part of its address, so an edited title gets a new picture everywhere.
  def share_image_version(title) = Digest::SHA256.hexdigest(title).first(8)

  def structured_data(data)
    tag.script({ "@context": "https://schema.org", **data }.to_json.html_safe, type: "application/ld+json")
  end

  def person_data
    { "@type": "Person", name: "JC Frane", url: about_url, sameAs: [ site.github_url, x_url ].compact_blank }
  end

  def site_data
    { "@type": "WebSite", name: site.site_name, description: site.summary, url: root_url, author: person_data }
  end

  def post_data(post)
    {
      "@type": "BlogPosting", headline: post.title, description: post.summary_or_excerpt, url: post_url(post),
      image: share_image_url, keywords: post.tags, author: person_data,
      datePublished: post.published_at.iso8601, dateModified: [ post.published_at, post.updated_at ].max.iso8601
    }
  end

  def x_url
    "https://x.com/#{site.x_username}" if site.x_username.present?
  end
end
