require "test_helper"

# Projects, pages, settings and pictures.
class Admin::ContentTest < ActionDispatch::IntegrationTest
  setup { sign_in }

  test "projects can be added, moved and deleted" do
    %w[ First Second ].each { |name| post admin_projects_path, params: { project: { name: name, section: "open_source" } } }
    second = Project.find_by!(name: "Second")

    patch move_admin_project_path(second, direction: "up")
    assert_equal [ "Second", "First" ], Project.in_order.map(&:name)
    patch move_admin_project_path(second, direction: "up")
    assert_equal [ "Second", "First" ], Project.in_order.map(&:name)
    get admin_projects_path
    assert_response :success

    delete admin_project_path(second)
    assert_equal [ "First" ], Project.all.map(&:name)
  end

  test "every page can be edited before it has been saved once" do
    Page::DEFAULTS.each_key do |key|
      get edit_admin_page_path(key)
      assert_response :success

      patch admin_page_path(key), params: { page: { heading: "New #{key} heading" } }
      get key == "home" ? root_path : "/#{key}"
      assert_select "h1", "New #{key} heading"
    end
  end

  test "a page that doesn't exist is not found" do
    get edit_admin_page_path("other")

    assert_response :not_found
  end

  test "settings change the site" do
    patch admin_settings_path, params: { setting: { site_name: "Frane", email: "hello@example.com" } }
    patch admin_settings_path, params: { setting: { site_name: "JCF" } }
    get about_path

    assert_equal 1, Setting.count
    assert_select "title", "About me: JCF"
    assert_select "a[href='mailto:hello@example.com']"
  end

  test "an uploaded picture gets a lasting address" do
    post admin_images_path, params: { file: file_fixture_upload("photo.png", "image/png") }
    assert_response :created
    assert_equal image_path(Image.sole), response.parsed_body["url"]

    get image_path(Image.sole)
    assert_response :redirect
    follow_redirect!
    assert_equal "image/png", response.media_type
  end

  test "a file that isn't a picture is refused" do
    post admin_images_path, params: { file: Rack::Test::UploadedFile.new(StringIO.new("<svg/>"), "image/svg+xml", original_filename: "a.svg") }

    assert_response :unprocessable_entity
    assert_equal "The picture must be a PNG, JPEG, WebP or GIF picture.", response.parsed_body["error"]
    assert_equal 0, Image.count
  end
end
