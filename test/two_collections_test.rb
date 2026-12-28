require "test_helper"

# Two collections with a document each by the same person: neither counts the other's
class AuthorsOfTwoCollectionsTest < ActionDispatch::IntegrationTest
  teardown { Htmseek::Dataset.shelves.clear }

  test "a name is looked up in the collection alone" do
    books = %w[garden general].map do |domain|
      place = make_collection("#{domain} one", domain:)
      remember_document("ferns", collection: place, source: make_source(collection: place), details: { "people" => [ { "name" => "Ann Lee" } ] })
    end

    books.each do |book|
      get at("/api/x/authors/count?q=Lee", book.collection)
      assert_equal 1, JSON.parse(response.body)["articles"]
      get at("/api/x/authors?q=Lee", book.collection)
      assert_equal [ book.id ], JSON.parse(response.body)["shown"]["articles"].map { it["id"] }
    end
  end
end
