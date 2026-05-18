Rails.application.routes.draw do
  root "migration_runs#index"

  resources :migration_runs, only: %i[index show create]
  resources :patients, only: %i[index] do
    delete :destroy_all, on: :collection
  end
end
