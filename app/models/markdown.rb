# Turns the Markdown that posts and pages are written in into HTML.
class Markdown
  OPTIONS = { extension: { header_ids: nil, table: true, strikethrough: true, autolink: true } }.freeze
  PLUGINS = { syntax_highlighter: { theme: "InspiredGitHub" } }.freeze

  def initialize(source)
    @source = source.to_s
  end

  def to_html
    document = fragment
    # Code can be wider than the page, so let the keyboard scroll it.
    document.css("pre").each { |code| code["tabindex"] = "0" }
    document.css("table").each { |table| table.wrap('<div class="scroll" tabindex="0"></div>') }
    document.to_html.html_safe
  end

  # The first paragraphs as plain text, for posts without a summary.
  def excerpt(length: 160)
    fragment.children.select { |node| node.name == "p" }.map(&:text).join(" ").squish.truncate(length, separator: " ", omission: "…")
  end

  private

  def fragment
    Nokogiri::HTML5.fragment(Commonmarker.to_html(@source, options: OPTIONS, plugins: PLUGINS))
  end
end
