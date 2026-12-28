Htmseek::Authors::Engine.routes.draw do
  get "people" => "people#index"
  get "teams" => "teams#index"
end
