# frozen_string_literal: true

MaquinaNewsletters::Engine.routes.draw do
  resources :newsletters do
    member do
      post  :test_send
      patch :approve
      patch :schedule
      patch :unschedule
      patch :back_to_draft
      patch :send_now
    end
    collection do
      get :preview
    end
  end

  root to: "newsletters#index"
end
