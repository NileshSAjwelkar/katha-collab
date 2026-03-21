Rails.application.routes.draw do
  devise_for :admin_users, ActiveAdmin::Devise.config
  ActiveAdmin.routes(self)
  # Regular user authentication
  devise_for :users
  
  # Mount Action Cable for real-time features
  mount ActionCable.server => '/cable'
  
  root "home#index"

  # Toast system examples
  resources :examples, only: [:index] do
    collection do
      post :create_success_example
      post :create_error_example
      post :warning_example
      post :info_example
      post :custom_example
      post :realtime_example
      post :broadcast_test_example
      post :multiple_example
      post :persistent_example
      # Stimulus toast examples
      post :stimulus_success_example
      post :stimulus_error_example
      post :stimulus_warning_example
      post :stimulus_info_example
    end
  end

  resources :stories do
    member do
      post :join
      delete :leave
      post :start_session
      post :pause_session
      post :resume_session
      get :end_session  # GET route for confirmation page
      post :end_session # POST route for actual action
      get :chat
    end

    resources :story_contributions, only: [ :create, :destroy ]
    resources :characters, except: [ :show ]
  end

  resources :notifications, only: [ :index ] do
    member do
      patch :mark_as_read
    end
    collection do
      patch :mark_all_as_read
      get :count
    end
  end

  get "home/index"
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  # root "posts#index"
end
