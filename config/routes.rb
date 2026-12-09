Rails.application.routes.draw do
  devise_for :users
  root to: "pages#home"

  # Ressource au singulier : un seul chien par utilisateur en V1 (/dog/new, /dog/edit).
  resource :dog, only: [ :new, :create, :edit, :update ]

  # index : l'historique « Mes balades » (balades terminées).
  resources :walks, only: [ :index, :new, :create, :show ] do
    member do
      # « Autre parcours » / « Réessayer » : nouvelle boucle avec les mêmes critères.
      patch :reroute
      # « Démarrer la balade »
      patch :start
      # Guidage : le navigateur envoie les positions GPS de la balade en cours.
      patch :track
      # « Terminer la balade » : affiche ensuite le rapport.
      patch :finish
    end
  end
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
