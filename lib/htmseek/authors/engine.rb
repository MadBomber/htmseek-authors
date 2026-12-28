# frozen_string_literal: true

module Htmseek
  class Authors
    # The controllers and routes, for when Rails is there. The core mounts its
    # routes at /c/:collection/api/x/authors.
    class Engine < Rails::Engine
      isolate_namespace Htmseek::Authors
    end
  end
end
