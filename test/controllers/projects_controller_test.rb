require "test_helper"

class ProjectsControllerTest < ActionDispatch::IntegrationTest
  test "projects are grouped by section, in order" do
    Project.create!(name: "Second", position: 2)
    Project.create!(name: "First", position: 1)
    Project.create!(name: "Big one", section: "featured")
    Project.create!(name: "Client work", section: "other")

    get projects_path

    assert_equal [ "First", "Second" ], css_select(".projects tbody th").map(&:text)
    assert_select ".featured h2", "Big one"
    assert_select ".other li", /Client work/
  end
end
