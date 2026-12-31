require "test_helper"

class MarkdownTest < ActiveSupport::TestCase
  test "scripts and other raw HTML are left out" do
    assert_no_match(/<script/, Markdown.new("Hi <script>alert(1)</script>").to_html)
  end

  test "code can be scrolled with the keyboard" do
    assert_match(/<pre[^>]* tabindex="0"/, Markdown.new("```ruby\n1\n```").to_html)
  end

  test "excerpt is plain text cut at a word" do
    assert_equal "Some bold words…", Markdown.new("# Title\n\nSome **bold** words in a row").excerpt(length: 18)
  end

  test "feed readers get full addresses" do
    html = Markdown.new("[Blog](/blog) ![Photo](/images/1)").to_html(base_url: "https://example.com/")

    assert_includes html, 'href="https://example.com/blog"'
    assert_includes html, 'src="https://example.com/images/1"'
  end
end
