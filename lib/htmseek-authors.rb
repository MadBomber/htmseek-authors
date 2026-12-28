# frozen_string_literal: true

require_relative "htmseek/authors"

# Who wrote the documents, and where they work, whatever source they are from.
#
# It has no tables. It reads the people of a document, which the core keeps in
# details["people"], in the order they are named: [{ "name" => "Ann Lee",
# "places" => ["Institute of Knees, Oslo"] }]. A source gives them with the
# document (Document#people), and an enricher that knows more gives them later
# (Enrichment#people). The core puts the two together in details["people"]: see
# Htmseek::Enriching::Gift. This reads what is there then.
# An enricher that is of no use without this says needs_extension: "authors".
Htmseek.register("htmseek-authors", title: "Authors", role: "Who wrote the documents, and where they work") do |plugin|
  root = Pathname(__dir__).join("..").expand_path

  plugin.extension "authors", title: "Authors"
  plugin.facets Htmseek::Authors::FACET, Htmseek::Authors::INSTITUTION
  plugin.views  Htmseek::Authors::VIEWS
  plugin.assets root.join("public")
  if defined?(Rails::Engine)
    require_relative "htmseek/authors/engine"
    plugin.engine Htmseek::Authors::Engine
  end
end
