Rails.application.routes.draw do
  namespace :admin do
    get "imports/new"
    get "imports/create"
  end
  devise_for :users
  root "pages#home"

  namespace :admin do
    get "import", to: "imports#new"
    post "import", to: "imports#create"
  end
end
