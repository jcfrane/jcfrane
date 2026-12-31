require "test_helper"

class PagesControllerTest < ActionDispatch::IntegrationTest
  test "every page works before there is any content" do
    [ root_path, blog_path, projects_path, about_path, feed_path, rails_health_check_path ].each do |path|
      get path

      assert_response :success, path
    end
  end

  test "home page shows the three newest posts and the chosen projects" do
    4.times { |n| Post.create!(title: "Post #{n}", body: "Text", published: true, published_at: n.days.ago) }
    Project.create!(name: "On home", on_home_page: true)
    Project.create!(name: "Not on home")

    get root_path

    assert_equal [ "Post 0", "Post 1", "Post 2" ], css_select(".summary h3").map(&:text)
    assert_select ".box li", text: /On home/
    assert_select ".box li", text: /Not on home/, count: 0
  end

  test "about page shows the saved text and hides empty parts" do
    Page.create!(key: "about", heading: "Who I am", introduction: "I **write** code.", phone_tools: "Swift")

    get about_path

    assert_select "title", "Who I am: JC Frane"
    assert_select "strong", "write"
    assert_equal [ "On the phone" ], css_select("dt").map(&:text)
    assert_select "h2", text: "Away from the keyboard", count: 0
  end

  test "public pages can be cached at the edge" do
    post = Post.create!(title: "Post", published: true, published_at: 1.day.ago)

    with_caching do
      [ root_path, blog_path, post_path(post), projects_path, about_path, feed_path ].each do |path|
        get path

        assert_includes response.headers["cache-control"], "public", path
        assert_includes response.headers["cache-control"], "s-maxage=300", path
        assert_nil response.headers["set-cookie"], path
      end
    end
  end

  private

  def with_caching
    ActionController::Base.perform_caching = true
    yield
  ensure
    ActionController::Base.perform_caching = false
  end
end
