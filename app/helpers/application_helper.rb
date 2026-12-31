module ApplicationHelper
  NAVIGATION = [
    [ "Home", "home", :root_path ],
    [ "Blog", "page", :blog_path ],
    [ "Projects", "folder", :projects_path ],
    [ "About me", "person", :about_path ]
  ].freeze

  def site = @site ||= Setting.current

  def markdown(text) = Markdown.new(text).to_html

  # "Blog: JC Frane", or only the site's name when a page has no title of its own.
  def page_title
    [ content_for(:title), site.site_name ].compact_blank.join(": ")
  end

  def page_description
    content_for(:description).presence || site.summary
  end

  def current_section?(path)
    path == root_path ? request.path == path : request.path.start_with?(path)
  end

  def long_date(time) = time.strftime("%-d %B %Y")

  def last_updated
    [ Post.published.maximum(:published_at), Project.maximum(:updated_at), Page.maximum(:updated_at) ].compact.max
  end
end
