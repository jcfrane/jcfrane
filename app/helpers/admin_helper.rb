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
    sign_out: '<path d="M10 4H5a1 1 0 0 0-1 1v14a1 1 0 0 0 1 1h5M15 8l4 4-4 4M19 12H9"/>'
  }.freeze

  def admin_icon(name)
    tag.svg ICONS.fetch(name).html_safe, class: "icon", viewBox: "0 0 24 24", "aria-hidden": true
  end

  def admin_link(label, icon, path, section: path)
    link_to path, aria: { current: ("page" if request.path.start_with?(section)) } do
      admin_icon(icon) + label
    end
  end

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
