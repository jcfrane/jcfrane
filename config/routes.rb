Rails.application.routes.draw do
  root "pages#home"
  get "about" => "pages#about"
  get "projects" => "projects#index"
  get "blog" => "posts#index"
  get "blog/:slug" => "posts#show", as: :post
  get "feed.xml" => "posts#feed", as: :feed, defaults: { format: :xml }

  get "images/:id" => "images#show", as: :image, constraints: { id: /\d+/ }

  get "share/site.png" => "share_images#site", as: :site_share_image
  get "share/pages/:key.png" => "share_images#page", as: :page_share_image
  get "share/posts/:slug.png" => "share_images#post", as: :post_share_image
  get "robots.txt" => "search_engines#robots", as: :robots
  get "sitemap.xml" => "search_engines#sitemap", as: :sitemap, defaults: { format: :xml }

  namespace :admin do
    root to: redirect("/admin/posts")
    get "sign-in" => "sessions#new"
    post "sign-in" => "sessions#create"
    delete "sign-out" => "sessions#destroy"

    resources :posts, except: :show, param: :slug
    match "preview" => "previews#show", via: %i[ post patch ]
    get "share-image.png" => "previews#share_image", as: :share_image
    resources :images, only: :create
    resources :projects, except: :show do
      patch :move, on: :member
    end
    resources :pages, only: %i[ index edit update ], param: :key
    resource :settings, only: %i[ show update ]
  end

  # Returns 200 when the app boots. Used by Docker and uptime checks.
  get "up" => "rails/health#show", as: :rails_health_check
end
