# frozen_string_literal: true

require "htmseek/contracts/installed"
return unless Htmseek::Contracts::Installed.run?(__FILE__)

require "test_helper"

# Two collections with a document each by the same person: neither counts the other's
class AuthorsOfTwoCollectionsTest < ActionDispatch::IntegrationTest
  test "a name is looked up in the collection alone" do
    books = %w[garden general].map do |domain|
      place = make_collection("#{domain} one", domain:)
      remember_document("ferns", collection: place, source: make_source(collection: place), details: { "people" => [ { "name" => "Ann Lee" } ] })
    end

    books.each do |book|
      get at("/api/x/authors/people?find=Lee", book.collection)
      assert_equal [ [ "Ann Lee", 1 ] ], JSON.parse(response.body)["authors"]["values"].map { it.values_at("name", "count") }
      get at("/api/results?f=facet.authors.Ann+Lee", book.collection)
      assert_equal [ book.id ], JSON.parse(response.body)["hits"].map { it["id"] }
    end
  end
end
