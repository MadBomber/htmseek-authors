require "test_helper"
require "support/accepts_a_query"
require_relative "support/kept"

# GET api/x/authors/people, and the two filters that the plugin declares
class AuthorsPeopleEndpointTest < ActionDispatch::IntegrationTest
  include AcceptsAQuery
  include SmallKept

  accepts_a_query "/api/x/authors/people"

  setup do
    @place = make_collection("Workplaces")
    source = make_source("w", collection: @place)
    { "1" => { "Lauren T Ptomey" => "University of Kansas", "Joseph Donnelly" => "University of Kansas" },
      "2" => { "L T Ptomey" => "Kansas City", "Joseph Donnelly" => nil },
      "3" => { "Ann Lee" => "University of Oslo" } }.each do |key, people|
      remember_document(key, collection: @place, source:, title: "Book #{key}", text: "Shade number #{key}.",
                        details: { "people" => people.map { |name, place| { "name" => name, "places" => Array(place) } } })
    end
  end

  # STOPGAP(6.2): after a request to a plugin's engine, session_path is below the engine,
  # so the sign_in of test_helper.rb finds nothing there
  def sign_in
    User.create!(email_address: "me@example.org", password: "long enough")
    post "/session", params: { email_address: "me@example.org", password: "long enough" }
  end

  def people(string = "") = ask_with(string, "/c/#{@place.slug}")

  def results(string)
    get "/c/#{@place.slug}/api/results?#{string}"
    response.parsed_body
  end

  test "the number at every author and institution is the total after choosing it" do
    [ "", "q=shade", "f=facet.authors.Joseph+Donnelly" ].each do |string|
      values = people(string).values_at("authors", "institutions").flat_map { it["values"] }
      assert_not_empty values

      values.reject { it["on"] }.each do |value|
        chosen = [ string.presence, URI.encode_www_form(f: value["filter"]) ].compact.join("&")
        assert_equal value["count"], results(chosen)["total"], "#{string} then #{value["name"]}"
      end
    end
  end

  test "above the limit of ids the number is still the total after choosing it" do
    with_kept(2) do
      [ "", "find=ptomey", "find=kansas", "find=ann", "find=donnelly" ].product([ "", "q=shade" ]).each do |find, narrowing|
        get "/c/#{@place.slug}/api/x/authors/people?#{[ find, narrowing ].join("&")}"
        values = response.parsed_body.values_at("authors", "institutions").flat_map { it["values"] }
        assert response.parsed_body["too_many"]

        assert_not_empty values, "#{find} #{narrowing}"
        values.each { assert_equal it["count"], results([ narrowing, URI.encode_www_form(f: it["filter"]) ].join("&"))["total"], "#{find} #{narrowing}: #{it["name"]}" }
      end
    end
  end

  test "above the limit of ids a document that names a person twice counts once" do
    source = make_source("twice", collection: @place)
    [ [ "Lauren T Ptomey", "L T Ptomey" ], [], [] ].each.with_index(4) do |names, key|
      remember_document(key.to_s, collection: @place, source:, title: "Book #{key}", text: "Shade number #{key}.",
                        details: { "people" => names.map { { "name" => it } } })
    end

    with_kept(5) do
      get "/c/#{@place.slug}/api/x/authors/people?find=ptomey&q=shade"

      assert response.parsed_body["too_many"]
      assert_equal [ [ "Lauren T Ptomey", 3 ] ], response.parsed_body["authors"]["values"].map { it.values_at("name", "count") }
      assert_equal 3, results("q=shade&f=facet.authors.L+T+Ptomey")["total"]
    end
  end

  test "above the limit of ids a name is found that HTM does not list" do
    with_kept(1) do
      get "/c/#{@place.slug}/api/x/authors/people?find=ann"

      assert_equal [ [ "Ann Lee", 1 ] ], response.parsed_body["authors"]["values"].map { it.values_at("name", "count") }
    end
  end

  test "what more documents are of than a filter holds is not offered" do
    with_kept(1) do
      values = people["institutions"]
      assert_not_includes values["values"].map { it["name"] }, "University of Kansas"
    end
  end

  test "any spelling of a person narrows to all of their documents" do
    assert_equal [ 2, 2 ], [ "Lauren+T+Ptomey", "L+T+Ptomey" ].map { results("f=facet.authors.#{it}")["total"] }
    assert_equal 1, results("f=facet.authors.Ann+Lee&f=facet.institution.oslo")["total"]
    assert_equal 0, results("f=facet.authors.Ann+Lee&f=facet.institution.kansas")["total"]
  end

  test "a name or an institution that nobody has is not known" do
    %w[facet.authors.Nobody facet.institution.Atlantis].each do |filter|
      assert_equal [ 0, [ filter ] ], results("f=#{filter}").values_at("total", "unknown")
    end
  end

  test "a forgotten document's people are gone" do
    Htmseek::Memory::Store.new(@place).forget(Document.first(collection_id: @place.id, title: "Book 3"), by: "me@example.org")

    assert_not_includes people["authors"]["values"].map { it["name"] }, "Ann Lee"
    assert_equal 0, results("f=facet.authors.Ann+Lee")["total"]
  end

  test "words are looked for, and too many of them are refused" do
    get "/c/#{@place.slug}/api/x/authors/people?find=ptomey"
    assert_equal [ "Lauren T Ptomey" ], response.parsed_body["authors"]["values"].map { it["name"] }

    get "/c/#{@place.slug}/api/x/authors/people?find=#{"a" * 201}"
    assert_response :bad_request
  end

  test "a private collection's people are not told to a visitor" do
    get "/c/#{@attic.slug}/api/x/authors/people"
    assert_response :not_found
  end
end
