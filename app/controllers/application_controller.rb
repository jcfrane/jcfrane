class ApplicationController < ActionController::Base
  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  private

  # Lets Laravel Cloud's edge keep a public page for five minutes, so the app can
  # sleep between visits. Browsers still check for a newer copy every time.
  # A response that sets a cookie is never cached, so don't touch the session.
  def cache_at_edge
    expires_in 0, public: true, "s-maxage": 5.minutes.to_i if perform_caching
  end
end
