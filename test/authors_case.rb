# frozen_string_literal: true

require "minitest/autorun"
require "htmseek/contracts" # of the application: its lib folder is where Ruby looks, see README.md
# The application: the stand-in for a search (Htmseek::Contracts::Searches) is made of its own classes. No database is asked
require Htmseek::Contracts::Names::ROOT.join("config/environment").to_s
require_relative "../lib/htmseek-authors"

# What the tests of the scripts need to find the application's file for plugins, /js/plugin.js
module AuthorsCase
  HERE = File.expand_path("..", __dir__)

  # @return [Hash{String => String}] for a script's test: where the application is
  def self.env = { "HTMSEEK_ROOT" => Htmseek::Contracts::Names::ROOT.to_s }
end
