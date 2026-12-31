# frozen_string_literal: true

require_relative "authors_case"
require "open3"

# The chart of teams, in the browser
class AuthorsTeamsScriptsTest < Minitest::Test
  def test_the_scripts
    skip "node is not installed" unless system("node", "--version", out: File::NULL, err: File::NULL)
    output, status = Open3.capture2e(AuthorsCase.env, "node", "--no-warnings", "--test", File.join(__dir__, "teams_test.mjs"))

    assert_predicate status, :success?, output
  end
end
