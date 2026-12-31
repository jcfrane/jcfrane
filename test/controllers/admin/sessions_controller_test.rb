require "test_helper"

class Admin::SessionsControllerTest < ActionDispatch::IntegrationTest
  test "every CMS address needs a sign-in" do
    post_record = Post.create!(title: "Post")

    [ admin_posts_path, edit_admin_post_path(post_record), admin_projects_path, edit_admin_page_path("home"), admin_settings_path ].each do |path|
      get path
      assert_redirected_to admin_sign_in_path, path
    end

    post admin_images_path
    assert_redirected_to admin_sign_in_path
    delete admin_post_path(post_record)
    assert_redirected_to admin_sign_in_path
    assert Post.exists?(post_record.id)
  end

  test "signing in and out" do
    sign_in
    get admin_posts_path
    assert_response :success
    assert_equal "no-store", response.headers["cache-control"]

    delete admin_sign_out_path
    get admin_posts_path
    assert_redirected_to admin_sign_in_path
  end

  test "a wrong password is refused" do
    User.create!(email: "me@example.com", password: "password")
    post admin_sign_in_path, params: { email: "me@example.com", password: "wrong" }
    get admin_posts_path

    assert_redirected_to admin_sign_in_path
  end

  test "a sign-in ends after 30 days" do
    sign_in

    travel 31.days do
      get admin_posts_path
      assert_redirected_to admin_sign_in_path
    end
  end

  test "CMS cookies are never sent with public pages" do
    sign_in

    assert Array(response.headers["set-cookie"]).flat_map { |header| header.split("\n") }.all? { |cookie| cookie.match?(/path=\/admin/i) }
  end
end
