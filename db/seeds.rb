# Sample content, so there is something to look at while building the site.
# The posts are made up. Never load them on the live site.
return unless Rails.env.development?

User.find_or_create_by!(email: "me@example.com") { |user| user.password = "password" }

github = "https://github.com/jcfrane"

[
  [ "I wrote a blog with no CMS. Now I’m building a CMS.", "2026-12-31", %w[ Rails CMS ],
    "laravel-md-blog keeps posts in Markdown files. This site keeps them in a database, behind an editor made for one person. Here is what changed.",
    <<~MARKDOWN ],
      Earlier this year I published [laravel-md-blog](#{github}/laravel-md-blog), a package that turns a folder of Markdown files into a blog. The pitch was one line: no database, no CMS, only files and a clean query API.

      A post was a file with a little front matter on top:

      ```yaml
      ---
      title: My First Post
      slug: my-first-post
      date: 2026-02-28
      tags: [laravel, php]
      published: true
      ---
      ```

      Then I started this site, and wanted to write from places where my editor and a git push aren’t handy. So the files are becoming rows in a database, with a form in front of them.

      ## What I kept

      I still write in Markdown. A post still has a title, a slug, a date, tags and an excerpt, and leaving the excerpt out still builds one from the first lines of the post.

      ## What the CMS adds

      - A preview of how a post looks on Google, Facebook and X before I publish it.
      - A share image for every page, drawn from the title when I don’t upload one.
      - Editable text for the home and about pages, in fixed fields.

      It has one user and it only knows this site. That is what keeps it small.
    MARKDOWN
  [ "Name your image sizes once", "2026-07-11", %w[ Laravel images ],
    "Laravel Lens moves crops, sizes and quality settings out of your templates and into named filter sets.",
    "Sample post. The real text goes here." ],
  [ "Sending less JSON", "2026-03-24", %w[ Laravel APIs ],
    "A listing page and a detail page rarely need the same fields. Resource scopes let the frontend say which set it wants.",
    "Sample post. The real text goes here." ],
  [ "A waiting period for wanting things", "2026-02-18", %w[ Swift iOS ],
    "Notes from designing Defer, an iPhone app that puts a pause between an impulse and a purchase.",
    "Sample post. The real text goes here." ]
].each do |title, date, tags, summary, body|
  Post.find_or_create_by!(title: title) do |post|
    post.assign_attributes(tags: tags, summary: summary, body: body, published: true, published_at: Time.zone.parse(date))
  end
end

[
  [ "Defer", "featured", "Swift", nil, false, "An iPhone app for the moment between wanting something and buying it. Write down the urge, pick a delay such as 24 hours or until payday, then decide with a clear head." ],
  [ "laravel-resource-scope", "open_source", "PHP", 9, true, "Control which fields your Laravel API resources return, by context such as listing or detail." ],
  [ "laravel-md-blog", "open_source", "PHP", 4, true, "Write blog posts as Markdown files with YAML front matter." ],
  [ "wamp-nativescript", "open_source", "TypeScript", 2, false, "The WAMP protocol for NativeScript websockets." ],
  [ "laravel-lens", "open_source", "PHP", 1, true, "Image sizes and effects set in config, processed on first request and cached." ]
].each.with_index(1) do |(name, section, language, stars, on_home_page, summary), position|
  Project.find_or_create_by!(name: name) do |project|
    project.assign_attributes(section: section, language: language, stars: stars, on_home_page: on_home_page,
      summary: summary, position: position, url: "#{github}/#{name.downcase}")
  end
end

Page.find_or_create_by!(key: "about") do |page|
  page.assign_attributes(**Page::DEFAULTS["about"], server_tools: "PHP with Laravel, and Ruby on Rails for this site",
    browser_tools: "TypeScript and Vue", phone_tools: "Swift")
end
