require "test_helper"

class PostsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @older = Post.create!(title: "Older", tags: %w[ Swift ], body: "First.", published: true, published_at: 1.year.ago)
    @newer = Post.create!(title: "I’m newer", tags: %w[ Rails ], body: "Second.", published: true, published_at: 1.day.ago)
    @draft = Post.create!(title: "Draft", tags: %w[ Secret ])
    @scheduled = Post.create!(title: "Scheduled", published: true, published_at: 1.day.from_now)
  end

  test "blog lists published posts only, newest first" do
    get blog_path

    assert_equal [ "I’m newer", "Older" ], css_select(".summary h3").map(&:text)
    assert_select ".topics .button", text: "Secret", count: 0
  end

  test "blog can be narrowed to one topic" do
    get blog_path(topic: "Swift")

    assert_equal [ "Older" ], css_select(".summary h3").map(&:text)
    assert_select ".topics [aria-current=page]", "Swift"
  end

  test "post shows its text and links to the one before it" do
    get "/blog/im-newer"

    assert_select "h1", "I’m newer"
    assert_select "article a[href=?]", post_path(@older)
  end

  test "drafts and scheduled posts are not public" do
    [ @draft, @scheduled ].each do |post|
      get post_path(post)

      assert_response :not_found
    end
  end

  test "feed holds published posts" do
    get feed_path

    titles = Nokogiri::XML(response.body).remove_namespaces!.xpath("//entry/title").map(&:text)
    assert_equal [ "I’m newer", "Older" ], titles
    assert_equal "application/xml", response.media_type
  end
end
