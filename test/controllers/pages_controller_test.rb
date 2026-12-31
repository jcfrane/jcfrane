require "test_helper"

class PagesControllerTest < ActionDispatch::IntegrationTest
  test "home page loads" do
    get root_path

    assert_response :success
    assert_select "h1", "JC Frane"
  end

  test "home page can be cached at the edge" do
    with_caching { get root_path }

    assert_includes response.headers["cache-control"], "public"
    assert_includes response.headers["cache-control"], "s-maxage=300"
    assert_nil response.headers["set-cookie"]
  end

  test "health check responds" do
    get rails_health_check_path

    assert_response :success
  end

  private

  def with_caching
    ActionController::Base.perform_caching = true
    yield
  ensure
    ActionController::Base.perform_caching = false
  end
end
