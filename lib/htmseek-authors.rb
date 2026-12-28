# frozen_string_literal: true

# Who wrote the documents, and where they work. What it shows is still in the
# core (lib/htmseek/authors.rb) and comes here with step 2.4.
Htmseek.register("htmseek-authors", title: "Authors", role: "Who wrote the documents, and where they work") do |plugin|
  plugin.extension "authors", title: "Authors"
end
