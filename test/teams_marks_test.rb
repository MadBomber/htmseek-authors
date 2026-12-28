require "test_helper"
require_relative "../../support/accepts_a_query"

# Every team of the chart, chosen as teams.js chooses it, by all of its documents: one gets as many
class TeamsMarksTest < ActionDispatch::IntegrationTest
  include AcceptsAQuery

  # Where no three documents are linked by an author there is no team to choose
  WITHOUT_TEAMS = [ "f=facet.keywords.sun&f=facet.keywords.prune", "f=name.plant.fern", "y=1999-2003", "f=only..FERNS-MOSSES" ].freeze

  QUERIES.each do |query|
    test "every team of #{query.inspect} gives the documents it shows" do
      shelve_long
      string = numbered(query)
      Htmseek::Memory.forget_recalls
      answering { get("/c/#{@shelf.slug}/api/x/authors/teams?#{string}") }

      teams = response.parsed_body.fetch("rows")
      assert_equal WITHOUT_TEAMS.include?(query), teams.empty?, string
      teams.each do |team|
        ids    = team["articles"].map { it["id"] }
        chosen = Htmseek::Query.read(string).with(Htmseek::Query::Filter.read("only..#{ids.join("-")}"))
        assert_equal ids.size, result(chosen.to_s).total, "#{string}: #{team["name"]}"
      end
    end
  end
end
