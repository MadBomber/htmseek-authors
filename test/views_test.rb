# frozen_string_literal: true

require_relative "../../htmseek/test_helper"
require_relative "../../../lib/htmseek/contracts"

class AuthorsViewsTest < Minitest::Test
  include Htmseek::Contracts::Views

  def views       = Htmseek::Authors::VIEWS
  def assets      = Rails.root.join("plugins/authors/public")
  def plugin_name = "authors"

  # The core's own list of people goes where this one is
  def test_the_names_take_the_place_of_the_people
    assert_equal "people", views.find { it.id == "authors.names" }.replaces
  end
end
