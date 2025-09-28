Rails.application.routes.draw do
  namespace :api do
    namespace :v1 do
      post 'create_payment', to: 'payments#create_payment'

      post 'mpesa_callback', to: "payments#mpesa_callback"
    end
  end
end
