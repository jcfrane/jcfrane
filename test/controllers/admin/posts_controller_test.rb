require "test_helper"

class Admin::PostsControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in }

  test "a draft stays private until it is published" do
    post admin_posts_path, params: { post: { title: "My post", tag_list: "Rails, CMS, ", body: "Hello" } }
    draft = Post.sole
    assert_equal [ "Rails", "CMS" ], draft.tags
    get post_path(draft)
    assert_response :not_found

    patch admin_post_path(draft), params: { post: { title: "My post", published: "true", published_at: "" } }
    get "/blog/my-post"
    assert_response :success

    patch admin_post_path(draft), params: { post: { title: "My post", published: "false" } }
    get "/blog/my-post"
    assert_response :not_found
  end

  test "a later date schedules the post, in Manila time" do
    post admin_posts_path, params: { post: { title: "Later", published: "true", published_at: "2099-01-01T09:00" } }

    assert_equal :scheduled, Post.sole.status
    assert_equal Time.utc(2099, 1, 1, 1), Post.sole.published_at
  end

  test "a post that can't be saved shows why and stays a draft" do
    Post.create!(title: "Taken")
    post admin_posts_path, params: { post: { title: "Other", slug: "taken", published: "true" } }

    assert_response :unprocessable_entity
    assert_select ".error", /Web address has already been taken/
    assert_select ".pill", "Draft"
  end

  test "changing the web address moves the post" do
    record = Post.create!(title: "Old")
    patch admin_post_path(record), params: { post: { slug: "Not valid" } }
    assert_response :unprocessable_entity

    patch admin_post_path(record), params: { post: { slug: "new" } }
    assert_redirected_to edit_admin_post_path("new")
  end

  test "preview shows unsaved text without saving it" do
    post admin_preview_path, params: { post: { title: "Draft title", body: "**Bold**" } }

    assert_select "h1", "Draft title"
    assert_select "strong", "Bold"
    assert_equal 0, Post.count
  end

  test "the editor's form is allowed to ask for a preview" do
    ActionController::Base.allow_forgery_protection = true
    get edit_admin_post_path(Post.create!(title: "Post"))
    token = css_select("main form input[name=authenticity_token]").first["value"]

    patch admin_preview_path, params: { authenticity_token: token, post: { title: "Post" } }
    assert_response :success
    patch admin_preview_path, params: { authenticity_token: "wrong", post: { title: "Post" } }
    assert_response :unprocessable_entity
  ensure
    ActionController::Base.allow_forgery_protection = false
  end

  test "a post can be deleted" do
    delete admin_post_path(Post.create!(title: "Gone"))

    assert_equal 0, Post.count
  end
end
