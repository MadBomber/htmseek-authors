require "test_helper"
require_relative "../../support/accepts_a_query"

# The teams are those of the documents of a query
class TeamsControllerTest < ActionDispatch::IntegrationTest
  include AcceptsAQuery
  accepts_a_query "/api/x/authors/teams"

  # After a request to a plugin's engine, session_path would be below it
  def sign_in
    User.create!(email_address: "me@example.org", password: "long enough")
    post "/session", params: { email_address: "me@example.org", password: "long enough" }
  end

  test "the teams are of the documents that match" do
    assert_equal [ 11, nil ], ask_with("").values_at("dated", "first")
    assert_equal 6, ask_with("y=2005-")["dated"] + ask_with("y=1998-2001")["dated"] - 5
    assert_equal 0, ask_with("q=zeppelin")["dated"]
  end

  test "of more documents than are read it says how many were" do
    stub_const(Htmseek::ResultSet, :KEPT, 4) do
      assert_equal [ 12, 4 ], ask_with("").values_at("total", "first")
    end
  end
end
