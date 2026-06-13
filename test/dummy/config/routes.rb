Rails.application.routes.draw do
  mount MaquinaNewsletters::Engine => "/backstage/newsletters"

  root "home#index"
end
