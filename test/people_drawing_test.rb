# frozen_string_literal: true

require "test_helper"

# The Graph tab looks people up through the finder of the authors facet: GET api/drawing
class AuthorsPeopleDrawingTest < ActionDispatch::IntegrationTest
  setup do
    @place = make_collection("Workplaces")
    source = make_source("w", collection: @place)
    # The same co-author tells that the two spellings are one person
    [ [ "Lauren T Ptomey", "Joseph Donnelly" ], [ "L T Ptomey", "Joseph Donnelly" ], [ "Lauren T Ptomey", "Joseph Donnelly" ], [ "Ann Lee" ] ].each.with_index(1) do |names, key|
      remember_document(key.to_s, collection: @place, source:, title: "Book #{key}", text: "Shade number #{key}.",
                        details: { "people" => names.map { { "name" => it } } })
    end
  end

  # STOPGAP(6.2): as in people_endpoint_test.rb
  def sign_in
    User.create!(email_address: "me@example.org", password: "long enough")
    post "/session", params: { email_address: "me@example.org", password: "long enough" }
  end

  def answer(path)
    get "/c/#{@place.slug}/api/#{path}"
    response.parsed_body
  end

  test "an author with two spellings is one node, with the number that the click gives" do
    nodes = answer("drawing")["shared"].select { it["group"] == "authors" && it["text"].end_with?("Ptomey") }

    assert_equal [ [ "Lauren T Ptomey", 3 ] ], nodes.map { [ it["text"], it["documents"].size ] }
    assert_equal 3, answer("results?#{URI.encode_www_form(f: nodes.first["filter"])}")["total"]
  end
end
