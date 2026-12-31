Rails.application.routes.draw do
  root "pages#home"
  get "about" => "pages#about"
  get "projects" => "projects#index"
  get "blog" => "posts#index"
  get "blog/:slug" => "posts#show", as: :post
  get "feed.xml" => "posts#feed", as: :feed, defaults: { format: :xml }

  # Returns 200 when the app boots. Used by Docker and uptime checks.
  get "up" => "rails/health#show", as: :rails_health_check
end
