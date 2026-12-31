# Only the CMS uses cookies. Keeping them under /admin means browsers never send one
# with a public page, so Laravel Cloud can cache those pages for everyone.
Rails.application.config.session_store :cookie_store, key: "_jcfrane_session", path: "/admin"
