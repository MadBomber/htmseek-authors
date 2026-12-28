# frozen_string_literal: true

require_relative "../../htmseek/test_helper"
require "open3"
require_relative "../../../lib/htmseek/contracts"

class AuthorsViewsTest < Minitest::Test
  include Htmseek::Contracts::Views

  def views       = Htmseek::Authors::VIEWS
  def assets      = Rails.root.join("plugins/authors/public")
  def plugin_name = "authors"

  def test_the_scripts
    skip "node is not installed" unless system("node", "--version", out: File::NULL, err: File::NULL)
    output, status = Open3.capture2e("node", "--no-warnings", "--test", File.join(__dir__, "people_panel_test.mjs"))

    assert_predicate status, :success?, output
  end

  # The core's own list of people goes where this one is
  def test_the_names_take_the_place_of_the_people
    assert_equal "people", views.find { it.id == "authors.names" }.replaces
  end
end
