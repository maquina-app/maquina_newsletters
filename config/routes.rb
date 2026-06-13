# frozen_string_literal: true

MaquinaNewsletters::Engine.routes.draw do
  resources :newsletters do
    # State transitions modeled as nested resources (CRUD, no custom actions).
    # `scope module: :newsletters` namespaces the CONTROLLER only — it adds no
    # path segment, so paths stay /newsletters/:newsletter_id/<resource>.
    scope module: :newsletters do
      resource :approval,      only: %i[create destroy]   # POST=approve, DELETE=back_to_draft
      resource :schedule,      only: %i[create destroy]   # POST=schedule, DELETE=unschedule
      resource :delivery,      only: %i[create]           # POST=send now
      resource :test_delivery, only: %i[create]           # POST=send a test email
      resource :preview,       only: %i[show]             # GET=preview iframe body
    end
  end

  root to: "newsletters#index"
end
