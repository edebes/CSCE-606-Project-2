Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  root "sessions#new_join"

  get  "/login",  to: "logins#new"
  post "/login",  to: "logins#create"
  post "/logout", to: "logins#destroy", as: :logout
  get "/signup", to: "registrations#new", as: :signup
  post "/signup", to: "registrations#create"
  post "question_sets", to: "question_sets#create"
  get "question_sets/new", to: "question_sets#new", as: "new_question_set"

  get "/history", to: "question_sets#history", as: :session_history

  resources :question_sets, only: [ :new, :create, :index, :edit, :update, :destroy ] do
    resources :questions, only: [ :new, :create, :edit, :update ]
    member do
      post :launch_session
    end
  end

  resources :questions, only: [ :edit, :update, :destroy ]

  # #29 / #31: students and TAs enter a session code here.
  get  "/sessions/join", to: "sessions#new_join", as: :join_session
  post "/sessions/join", to: "sessions#join"

  resources :sessions, only: [ :show ] do
    member do
      # #10: host ends the live session (POST); leave is for non-hosts.
      post :end, action: :end_session
      post :leave
      get :summary
    end
    resources :responses, only: [ :create ]
  end

  resources :courses, only: [ :index, :new, :create ] do
    collection do
      post :join
    end

    member do
      patch "members/:user_id", action: :update_member_role, as: :member_role
    end
  end

  get "/sessions/:session_id/feedback", to: "feedbacks#new"
  post "/sessions/:session_id/feedback", to: "feedbacks#send_feedback", as: :session_send_feedback
end
