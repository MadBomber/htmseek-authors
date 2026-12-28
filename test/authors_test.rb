# frozen_string_literal: true

require_relative "../../htmseek/test_helper"

class HtmseekAuthorsTest < Minitest::Test
  CRNIC = "Linda Crnic Institute, University of Colorado, Aurora, USA"

  def data
    @data ||= HtmseekTestRows.dataset(documents: [
      HtmseekTestRows.article(1, "Trisomy and leukemia", authors: [ "Joaquín M Espinosa", "Bo Li" ], where: { "Joaquín M Espinosa" => CRNIC, "Bo Li" => "University of Oslo, Norway" }),
      HtmseekTestRows.article(2, "Trisomy and exercise", date: Date.new(2020, 1, 2), authors: [ "J M Espinosa", "Bo Li", "Cy Lindgren" ])
    ])
  end

  def authors = Htmseek::Authors.for(data)
  def names(query) = authors.find(query).people.map(&:name)

  def test_a_name_is_found_however_it_is_written
    [ "espinosa", "Joaquin Espinosa", "Espinosa, JM", "J. M. Espinosa" ].each { assert_equal [ "Joaquín M Espinosa" ], names(it), it }
    assert_equal [ 1, 2 ], authors.find("espinosa").people.first.article_ids
  end

  def test_whole_words_come_before_beginnings
    assert_equal [ "Bo Li" ], names("Li")
    assert_equal [ "Cy Lindgren" ], names("lindg")
  end

  def test_an_institution_needs_all_words_in_one_affiliation
    assert_equal [ 1 ], authors.find("University of Colorado").places.map { it[1] }
    assert_predicate authors.find("Oslo Colorado"), :none?
  end

  def test_a_misspelled_word_is_corrected_only_when_nothing_has_it
    found = authors.find("linda crinic")

    assert found.corrected
    assert_equal %w[linda crnic], found.words
    refute authors.find("crnic").corrected
  end

  def test_an_author_comes_with_articles_and_interests
    shown = authors.answer("espinosa")[:shown]

    assert_equal [ "author", [ "J M Espinosa" ], [ CRNIC ] ], shown.values_at(:kind, :spellings, :places)
    assert_equal [ 1, 2 ], shown[:articles].map { it[:id] }, "the newest first"
    assert_includes shown[:interests][:entities].map { it[:name] }, "cytarabine"
  end

  def test_what_every_article_has_is_no_interest
    refute_includes authors.interests([ 1 ])[:tags].map { it[:name] }, "down syndrome"
    assert_equal [ "leukemia" ], authors.interests([ 1 ])[:tags].map { it[:name] }
  end

  def test_an_institution_comes_with_its_authors_and_one_can_be_chosen
    answer = authors.answer("university")

    assert_equal({ articles: 1, authors: 2 }, answer[:institution])
    assert_equal [ "Bo Li", "Joaquín M Espinosa" ], answer[:shown][:authors].map { it[:name] }
    assert_equal "Bo Li", authors.answer("university", name: "Bo Li")[:shown][:name]
  end

  def test_nothing_found_shows_nothing
    assert_nil authors.answer("zzzqqq")[:shown]
    assert_nil authors.answer("...")[:shown]
    assert_equal [ 2, 0 ], [ authors.count("Espinosa"), authors.count("exercise") ]
  end
end

class HtmseekAuthorsRouteTest < Minitest::Test
  include HtmseekRequests

  def setup = shelve(HtmseekTestRows.dataset)
  def teardown = forget_shelves

  def test_everybody_may_search_by_author
    get at("/api/x/authors?q=Ann%20Lee")

    assert_equal 200, last_response.status
    assert_equal 2, JSON.parse(last_response.body)["shown"]["articles"].size
  end

  def test_how_many_articles_are_by_somebody
    get at("/api/x/authors/count?q=Lee")

    assert_equal({ "articles" => 2 }, JSON.parse(last_response.body))
  end

  def test_the_teams_are_those_of_the_articles_the_filters_leave
    assert_equal([ 2, 1 ], [ "", "?from=2024" ].map { get(at("/api/x/authors/teams#{it}")) && JSON.parse(last_response.body)["dated"] })
  end

  def test_a_name_is_needed
    [ "", "?q=", "?q[]=x", "?q=#{'a' * 201}" ].each { get(at("/api/x/authors#{it}")) && assert_equal(400, last_response.status, it) }
  end
end
