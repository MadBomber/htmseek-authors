Htmseek::Authors::Engine.routes.draw do
  root "searches#index"
  get "count" => "searches#count"
  get "teams" => "teams#index"
end
