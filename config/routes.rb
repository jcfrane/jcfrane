Rails.application.routes.draw do
  root "pages#home"
  get "about" => "pages#about"
  get "projects" => "projects#index"
  get "blog" => "posts#index"
  get "blog/:slug" => "posts#show", as: :post
  get "feed.xml" => "posts#feed", as: :feed, defaults: { format: :xml }

  get "images/:id" => "images#show", as: :image, constraints: { id: /\d+/ }

  namespace :admin do
    root to: redirect("/admin/posts")
    get "sign-in" => "sessions#new"
    post "sign-in" => "sessions#create"
    delete "sign-out" => "sessions#destroy"

    resources :posts, except: :show, param: :slug
    match "preview" => "previews#show", via: %i[ post patch ]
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
