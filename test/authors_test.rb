# frozen_string_literal: true

require_relative "../../htmseek/test_helper"

# Who is found by a name, an institution or words
class HtmseekAuthorsTest < Minitest::Test
  CRNIC = "Linda Crnic Institute, University of Colorado, Aurora, USA"

  def paper(id, people) = Htmseek::Authors::Paper.new(id:, people: people.map { |name, places| Htmseek::Person.new(name:, places: Array(places)) })

  def authors
    @authors ||= Htmseek::Authors.new([
      paper(1, "Joaquín M Espinosa" => CRNIC, "Bo Li" => "University of Oslo, Norway"),
      paper(2, "J M Espinosa" => nil, "Bo Li" => nil, "Cy Lindgren" => "Colorado State University")
    ])
  end

  def names(query) = authors.find(query).people.map(&:name)

  def test_a_name_is_found_however_it_is_written
    [ "espinosa", "Joaquin Espinosa", "Espinosa, JM", "J. M. Espinosa" ].each { assert_equal [ "Joaquín M Espinosa" ], names(it), it }
  end

  def test_a_person_has_the_documents_of_every_spelling
    [ "Joaquín M Espinosa", "J M Espinosa" ].each { assert_equal [ 1, 2 ], authors.person_ids(it), it }
    assert_nil authors.person_ids("Espinosa")
    assert_nil authors.person_ids("Nobody")
  end

  def test_whole_words_come_before_beginnings
    assert_equal [ "Bo Li" ], names("Li")
    assert_equal [ "Cy Lindgren" ], names("lindg")
  end

  def test_an_institution_needs_all_words_in_one_affiliation
    assert_equal [ 1 ], authors.institution_ids("University of Colorado Aurora")
    assert_equal [ 1, 2 ], authors.institution_ids("colorado")
    assert_equal [ 1, 2 ], authors.institution_ids("univers colo")
    assert_nil authors.institution_ids("Oslo Colorado")
    assert_nil authors.institution_ids("...")
  end

  def test_each_affiliation_knows_its_documents
    assert_equal [ 1 ], authors.affiliations.to_h[CRNIC]
    assert_equal 3, authors.affiliations.to_h.size
  end

  def test_a_misspelled_word_is_corrected_only_when_nothing_has_it
    found = authors.find("linda crinic")

    assert found.corrected
    assert_equal %w[linda crnic], found.words
    refute authors.find("crnic").corrected
  end

  def test_at_most_a_few_words_are_corrected
    assert authors.find("linda crinic instutute").corrected
    refute authors.find("lnda crinic instutute colorad").corrected, "four misspelled words are not looked into"
  end

  def test_only_so_many_corrections_are_tried
    words = %w[crinic instutute colorad]

    assert_operator authors.guesses(words).size, :<=, Htmseek::Authors::Spelling::TRIED
    assert_equal %w[crnic institute colorado], authors.guesses(words).first
  end

  def test_nothing_is_found_by_nothing
    assert_predicate authors.find("zzzqqq"), :none?
    assert_predicate authors.find("..."), :none?
  end
end

class HtmseekAuthorsRouteTest < Minitest::Test
  include HtmseekRequests

  def setup = shelve(HtmseekTestRows.dataset)
  def teardown = forget_shelves

  def test_the_teams_are_those_of_the_articles_the_filters_leave
    assert_equal([ 2, 1 ], [ "", "?from=2024" ].map { get(at("/api/x/authors/teams#{it}")) && JSON.parse(last_response.body)["dated"] })
  end
end
