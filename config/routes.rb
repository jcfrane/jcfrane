Rails.application.routes.draw do
  root "pages#home"

  # Returns 200 when the app boots. Used by Docker and uptime checks.
  get "up" => "rails/health#show", as: :rails_health_check
end
