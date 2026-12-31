# frozen_string_literal: true

require_relative "lib/htmseek/authors/version"

Gem::Specification.new do |spec|
  spec.name        = "htmseek-authors"
  spec.version     = Htmseek::Authors::VERSION
  spec.authors     = [ "Dewayne VanHoozer" ]
  spec.summary     = "Who wrote the documents of an HTMseek collection, and where they work"
  spec.description = "A plugin for HTMseek, a Rails application on the HTM gem. It puts the spellings of a name together as one person, " \
                     "finds people by name, institution or words, lets a search be narrowed by an author or an institution, " \
                     "and draws who writes with whom: a panel of people and a chart of teams beside what a search found."
  spec.homepage    = "https://github.com/MadBomber/htmseek-authors"
  spec.license     = "MIT"

  # As the application. HTMseek is an application and no gem, so it is no dependency here: README.md says which
  # state of it this version is built against.
  spec.required_ruby_version = ">= 4.1"

  spec.metadata = {
    "source_code_uri"       => spec.homepage,
    "changelog_uri"         => "#{spec.homepage}/blob/main/CHANGELOG.md",
    "rubygems_mfa_required" => "true",
    "allowed_push_host"     => "https://rubygems.org"
  }

  # All that the plugin is made of, not Ruby alone: the controllers of its engine in app/, its routes, and the
  # scripts and the style sheet that the application serves from public/. test/ is in it, with the tests of the
  # scripts (.mjs), so that the application can run this plugin's own tests at the revision that it has locked
  spec.files         = Dir.chdir(__dir__) { Dir.glob(%w[lib/**/*.rb app/**/*.rb config/**/*.rb public/**/*.{js,css} test/**/*.{rb,mjs} docs/manual.md README.md CHANGELOG.md LICENSE]) }
  spec.require_paths = [ "lib" ]
end
