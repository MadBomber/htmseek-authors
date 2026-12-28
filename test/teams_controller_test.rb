require "test_helper"
require_relative "../../support/accepts_a_query"
require "support/statements"

# The teams are those of the documents of a query
class TeamsControllerTest < ActionDispatch::IntegrationTest
  include AcceptsAQuery
  include Statements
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

  test "the documents are read by one statement however many they are, and no dataset is made" do
    Htmseek::Dataset.stub(:part, ->(*) { flunk "It reads a dataset." }) do
      Htmseek::Dataset.stub(:for, ->(*) { flunk "It reads the collection." }) do
        counts = [ "f=facet.room.cellar", "" ].map do |query|
          Htmseek::ResultSet::Asking.reset!
          statements_of { ask_with(query) }.grep(/people/).size
        end
        assert_equal [ 1, 1 ], counts
      end
    end
  end

  test "of a search they are worked out once, until the collection changes" do
    first = ask_with("q=shade")
    assert_empty statements_of { assert_equal first, ask_with("q=shade") }.grep(/people/)
    assert_equal 1, statements_of { ask_with("q=sun") }.grep(/people/).size
  end

  test "of a document with very many authors only the first are paired, and that is said" do
    Document.where(id: ids(:ferns)).update(details: Sequel.pg_jsonb("people" => Array.new(120) { { "name" => "Aa B#{it}", "places" => [] } }))
    answer = ask_with("f=only..#{ids(:ferns).first}")

    assert_equal [ 1, 50, 50 ], answer.values_at("cut", "most", "authors")
  end
end
