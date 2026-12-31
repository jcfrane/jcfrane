require "test_helper"

class SearchAndSocialTest < ActionDispatch::IntegrationTest
  setup do
    @post = Post.create!(title: "Tom & Jerry's </script> post", slug: "tom", summary: "A summary.", tags: %w[ Rails ],
      published: true, published_at: 1.day.ago)
    @draft = Post.create!(title: "Draft")
  end

  test "a post describes itself to search engines and social media" do
    get post_path(@post)

    assert_equal "http://www.example.com/blog/tom", css_select("link[rel=canonical]").first["href"]
    assert_equal @post.title, meta("og:title")
    assert_equal "A summary.", meta("og:description")
    assert_equal "article", meta("og:type")
    assert_match %r{\Ahttp://www.example.com/share/posts/tom.png\?v=\h{8}\z}, meta("og:image")

    data = JSON.parse(css_select("script[type='application/ld+json']").first.text)
    assert_equal [ "BlogPosting", @post.title ], data.values_at("@type", "headline")
  end

  test "settings add the X account and Google's code, and can hide the site" do
    Setting.create!(x_username: "@jc", google_verification: '<meta name="google-site-verification" content="abc123" />',
      listed_in_search: false)
    get root_path

    assert_select "meta[name='twitter:creator'][content='@jc']"
    assert_select "meta[name='google-site-verification'][content=abc123]"
    assert_select "meta[name=robots][content=noindex]"
  end

  test "a filtered blog list points to the full one" do
    get blog_path(topic: "Rails")

    assert_equal blog_url, css_select("link[rel=canonical]").first["href"]
  end

  test "sitemap lists public pages only, and robots.txt points to it" do
    get sitemap_path
    addresses = Nokogiri::XML(response.body).remove_namespaces!.xpath("//loc").map(&:text)
    assert_equal [ root_url, blog_url, projects_url, about_url, post_url(@post) ], addresses

    get robots_path
    assert_includes response.body, "Sitemap: #{sitemap_url}"
  end

  test "share images are drawn for the site, pages and public posts" do
    [ site_share_image_path, page_share_image_path("about"), post_share_image_path(@post) ].each do |path|
      get path

      assert_response :success, path
      assert_equal "image/png", response.media_type
      assert_equal [ 1200, 630 ], Vips::Image.new_from_buffer(response.body, "").size
    end

    get post_share_image_path(@draft)
    assert_response :not_found
  end

  test "an uploaded picture replaces the site's share image" do
    Setting.create!(share_image: { io: file_fixture("photo.png").open, filename: "photo.png" })
    get site_share_image_path

    assert_equal [ 1200, 630 ], Vips::Image.new_from_buffer(response.body, "").size
  end

  test "very long titles still fit" do
    assert_nothing_raised { ShareImage.for_title("Supercalifragilistic " * 40).to_png }
    assert_nothing_raised { ShareImage.for_title("").to_png }
  end

  private

  def meta(property) = css_select("meta[property='#{property}']").first["content"]
end
