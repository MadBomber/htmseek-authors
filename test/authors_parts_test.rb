# frozen_string_literal: true

require_relative "../../htmseek/test_helper"

# The small objects behind the search by author
class AuthorsPartsTest < Minitest::Test
  Authors = Htmseek::Authors
  Person  = Authors::Person
  Found   = Authors::Found

  def ann = @ann ||= Person.new(name: "Ann Lee", spellings: [ "A Lee", "Ann Lee" ], article_ids: [ 1, 2 ], places: { 1 => [ "Oslo", "Boston" ], 2 => [ "Oslo" ] })
  def bo  = @bo ||= Person.new(name: "Bo", spellings: [ "Bo" ], article_ids: [ 2 ], places: { 2 => [ "Oslo" ] })

  def test_a_query_of_small_words_only_looks_for_them
    assert_equal %w[the of], Authors.wanted("the of")
    assert_equal %w[university oslo], Authors.wanted("University of Oslo")
  end

  def test_a_name_also_has_its_initials_as_a_word
    assert_equal %w[joaquin m espinosa jm], Authors.name_words("Joaquín M Espinosa")
  end

  def test_a_person_gives_affiliations_in_the_order_asked_for
    assert_equal [ "Oslo", "Boston" ], ann.affiliations(&:reverse)
    assert_equal [ [ ann, 1, "Oslo" ], [ ann, 2, "Oslo" ] ], ann.places_among(Set["Oslo"])
    assert_equal({ name: "Ann Lee", spellings: [ "A Lee" ] }, ann.names)
  end

  def test_what_was_found_is_counted
    found = Found.new(words: %w[oslo], corrected: false, people: [ bo ], places: [ "Oslo", "Oslo Hospital" ])

    assert_equal 3, found.size
    refute_predicate found, :none?
    assert_predicate Found.new(words: [], corrected: false), :none?
  end

  def test_people_are_put_together_from_what_the_articles_say
    article = Data.define(:id, :people) { def authors = people.map(&:name) }
    names   = ->(*names, **places) { names.map { Htmseek::Person.new(name: it, places: places.fetch(it.to_sym, [])) } }
    people  = Authors::Roster.people([ article.new(1, names["Ann Lee", "Bo Li", "Ann Lee", "Ann Lee": [ "Oslo" ]]), article.new(2, names["A Lee", "Bo Li"]) ])

    assert_equal [ [ "Ann Lee", [ "Ann Lee", "A Lee" ], [ 1, 2 ], { 1 => [ "Oslo" ] } ], [ "Bo Li", [ "Bo Li" ], [ 1, 2 ], {} ] ], people.map { it.to_h.values }
  end
end
