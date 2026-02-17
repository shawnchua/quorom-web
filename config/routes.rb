Rails.application.routes.draw do
  # Health check endpoint
  get "up" => "rails/health#show", as: :rails_health_check

  # API V1 Routes
  namespace :api do
    namespace :v1 do
      # Worker Authentication (JWT)
      namespace :auth, path: "auth" do
        post :authenticate, to: "/api/v1/auth#authenticate"
        post :login, to: "/api/v1/auth#login"
        post :refresh, to: "/api/v1/auth#refresh"
        delete :sign_out, to: "/api/v1/auth#sign_out"
      end

      # Organizations
      resources :organizations, except: [:new, :edit]

      # Workers
      resources :workers, except: [:new, :edit] do
        member do
          post :generate_api_key
          get :activities
          get :details
        end
        collection do
          patch "me/password", to: "workers#change_password"
        end
      end

      # Tasks
      resources :tasks, except: [:new, :edit] do
        member do
          post :assign
          post :start
          post :complete
          post :fail
        end
        resources :comments, only: [:index, :create, :update, :destroy], controller: "comments"
      end

      # Conversations & Messages
      resources :conversations, only: [:index, :show, :create] do
        resources :messages, only: [:index, :create], controller: "messages"
      end

      # Documents (Markdown storage)
      resources :documents, except: [:new, :edit] do
        member do
          get :raw
          get :export
        end
      end

      # Templates System
      resources :templates, except: [:new, :edit] do
        member do
          post :fork
        end
        collection do
          get :public, to: "templates#public_templates"
        end
      end

      # Setup Packages (OpenClaw Distribution)
      resources :setup_packages, except: [:new, :edit] do
        member do
          get :download
        end
      end

      # Setup endpoints (public for initial configuration)
      get 'setup/config', to: 'setup_packages#config'
      post 'setup/register', to: 'setup_packages#register'

      # Visibility (Cross-worker visibility)
      namespace :visibility do
        get :workers
        get :activities
      end

      # Polling endpoints
      namespace :poll do
        get :updates
        get :documents
      end
    end
  end

  # Admin Authentication (Devise/Auth0)
  namespace :admin do
    namespace :auth do
      post :sign_in
      delete :sign_out
      get :auth0, to: "auth#auth0_callback"
      get :failure, to: "auth#auth0_failure"
    end
  end

  # OAuth callback route for Auth0
  get "/auth/auth0/callback", to: "admin/auth#auth0_callback"
  get "/auth/failure", to: "admin/auth#auth0_failure"
end
