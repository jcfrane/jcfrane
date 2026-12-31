module AdminHelper
  SECTION_NAMES = { "featured" => "Featured", "open_source" => "Open source", "other" => "Other work" }.freeze
  PAGE_NAMES = { "home" => "Home", "about" => "About me", "blog" => "Blog", "projects" => "Projects" }.freeze

  # Outline icons, drawn on a 24 by 24 grid.
  ICONS = {
    posts: '<path d="M14 3H6a1 1 0 0 0-1 1v16a1 1 0 0 0 1 1h12a1 1 0 0 0 1-1V8z"/><path d="M14 3v5h5M9 13h6M9 17h4"/>',
    projects: '<path d="M3 7a1 1 0 0 1 1-1h5l2 2h9a1 1 0 0 1 1 1v9a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1z"/>',
    pages: '<rect x="3" y="4" width="18" height="16" rx="1"/><path d="M3 9h18M9 9v11"/>',
    settings: '<path d="M4 7h10M18 7h2M4 17h2M10 17h10"/><circle cx="16" cy="7" r="2"/><circle cx="8" cy="17" r="2"/>',
    site: '<path d="M14 4h6v6M20 4l-9 9M18 14v5a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1V7a1 1 0 0 1 1-1h5"/>',
    sign_out: '<path d="M10 4H5a1 1 0 0 0-1 1v14a1 1 0 0 0 1 1h5M15 8l4 4-4 4M19 12H9"/>',
    bold: '<path d="M7 5h6a3.5 3.5 0 0 1 0 7H7zM7 12h7a3.5 3.5 0 0 1 0 7H7z"/>',
    italic: '<path d="M10 5h8M6 19h8M14 5l-4 14"/>',
    heading: '<path d="M6 5v14M18 5v14M6 12h12"/>',
    link: '<path d="M10 14a4 4 0 0 0 6 .5l3-3a4 4 0 0 0-5.7-5.7l-1.6 1.6"/><path d="M14 10a4 4 0 0 0-6-.5l-3 3a4 4 0 0 0 5.7 5.7l1.6-1.6"/>',
    quote: '<path d="M4 5v14M9 8h11M9 12h11M9 16h7"/>',
    list: '<path d="M9 6h11M9 12h11M9 18h11M4.5 6h.01M4.5 12h.01M4.5 18h.01"/>',
    numbers: '<path d="M10 6h10M10 12h10M10 18h10M4 4.5 5.5 4v4.5M4 14.5c0-1.5 2.5-1.5 2.5 0 0 1-2.5 1.5-2.5 3h2.5"/>',
    code: '<path d="m8 7-5 5 5 5M16 7l5 5-5 5"/>',
    codeblock: '<rect x="3" y="4" width="18" height="16" rx="2"/><path d="m9 9-3 3 3 3M15 9l3 3-3 3"/>',
    picture: '<rect x="3" y="4" width="18" height="16" rx="2"/><circle cx="8.5" cy="9.5" r="1.5"/><path d="m4 18 5-5 3 3 4-4 4 4"/>',
    undo: '<path d="M8 5 4 9l4 4M4 9h10a5 5 0 0 1 0 10h-4"/>',
    redo: '<path d="m16 5 4 4-4 4M20 9H10a5 5 0 0 0 0 10h4"/>',
    full: '<path d="M4 9V4h5M20 9V4h-5M4 15v5h5M20 15v5h-5"/>'
  }.freeze

  EDITOR_TOOLS = {
    heading: "Heading", bold: "Bold (⌘B or Ctrl+B)", italic: "Italic (⌘I or Ctrl+I)", link: "Link (⌘K or Ctrl+K)",
    list: "List", numbers: "Numbered list", quote: "Quote", code: "Code (⌘E or Ctrl+E)", codeblock: "Code block"
  }.freeze

  def admin_icon(name)
    tag.svg ICONS.fetch(name).html_safe, class: "icon", viewBox: "0 0 24 24", "aria-hidden": true
  end

  def admin_link(label, icon, path, section: path)
    link_to path, aria: { current: ("page" if request.path.start_with?(section)) } do
      admin_icon(icon) + label
    end
  end

  THEMES = { "auto" => "Auto", "light" => "Light", "dark" => "Dark" }.freeze

  def status_pill(post)
    tag.span post.status.to_s.capitalize, class: "pill pill-#{post.status}"
  end

  # A label, its input, and either what went wrong or a hint.
  def admin_field(form, name, label, as: :text_field, hint: nil, errors_on: name, **options)
    error = form.object.errors[errors_on].first
    note_id = form.field_id(name, :note) if error || hint
    input = form.public_send(as, name, **options, aria: { describedby: note_id, invalid: (true if error) })
    note = tag.p(error ? "#{label} #{error}." : hint, id: note_id, class: error ? "error" : "hint") if note_id

    tag.div safe_join([ form.label(name, label), input, note ].compact), class: "field"
  end
end
