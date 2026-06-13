# frozen_string_literal: true

MaquinaNewsletters::Engine.routes.draw do
  # Preview route: must be declared BEFORE `resources :newsletters` because
  # the `show` action uses `:id` which would otherwise match the literal
  # "preview" string and shadow this route.
  get "newsletters/preview", to: "previews#show", as: :preview_newsletter

  resources :newsletters do
    member do
      post  :test_send
      patch :approve
      patch :schedule
      patch :unschedule
      patch :back_to_draft
      patch :send_now
    end
  end

  root to: "newsletters#index"
end
