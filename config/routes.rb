Rails.application.routes.draw do
  root "workspaces#index"
  devise_for :users, skip: :registrations
  devise_scope :user do
    get "users/sign_up", to: "registrations#new", as: :new_user_registration
    post "users", to: "registrations#create", as: :user_registration
  end
  ActiveAdmin.routes(self)

  resources :workspaces, only: %i[index show] do
    resources :projects, except: :index
    resource :team, only: :show
    resources :invitations, only: :create
    resource :billing, controller: "billing", only: :show do
      post :checkout
      post :portal
    end
  end
  get "join", to: "invitations#show", as: :join
  post "join", to: "invitations#accept"
  post "webhooks/stripe", to: "stripe_webhooks#create"
  get "up", to: "rails/health#show"

  namespace :api do
    namespace :v1 do
      post "token", to: "tokens#create"
      resources :workspaces, only: :index do
        resources :projects
      end
    end
  end
end
