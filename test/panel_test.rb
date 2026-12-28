# frozen_string_literal: true

require_relative "../../htmseek/test_helper"
require_relative "support/kept"

# What the panel counts, over a set that is made up: no database
class AuthorsPanelTest < Minitest::Test
  include SmallKept

  # A result set as far as the panel looks at it. narrowed: filter => how many documents are left by it
  Listed = Data.define(:ids, :query, :whole, :counted, :left) do
    def complete?    = whole
    def total        = ids.size
    def suggestions  = []

    def facets(by:) = by.empty? ? { total: left.fetch(query.filters.last.value) } : { metadata: { "authors" => counted } }

    def narrowed
      with(query: yield(query))
    end
  end

  OSLO = "University of Oslo, Norway"

  def authors
    @authors ||= Htmseek::Authors.new([
      paper(1, "Lauren T Ptomey" => OSLO, "Joseph Donnelly" => "University of Kansas"),
      paper(2, "L T Ptomey" => "university of Oslo, Norway.", "J Donnelly" => nil),
      paper(3, "Ann Lee" => "Oslo")
    ])
  end

  def paper(id, people) = Htmseek::Authors::Paper.new(id:, people: people.map { |name, places| Htmseek::Person.new(name:, places: Array(places)) })

  # A set that is not listed in full is one that is narrowed by years
  def set(ids, string = "", whole: true, counted: {}, left: {})
    string = "y=2000-" if string.empty? && !whole
    Listed.new(ids:, query: Htmseek::Query.read(string), whole:, counted:, left:)
  end

  def panel(ids, string = "", whole: true, counted: {}, left: {}, **) = Htmseek::Authors::Panel.new(set(ids, string, whole:, counted:, left:), authors, **)

  def shown(list) = list[:values].map { it.values_at(:name, :count) }

  def test_a_person_is_counted_once_however_the_name_is_written
    assert_equal [ [ "Joseph Donnelly", 2 ], [ "Lauren T Ptomey", 2 ], [ "Ann Lee", 1 ] ], shown(panel([ 1, 2, 3 ]).people)
    assert_equal [ [ "Joseph Donnelly", 1 ], [ "Lauren T Ptomey", 1 ] ], shown(panel([ 2 ]).people)
  end

  def test_a_name_has_the_filter_that_chooses_it
    assert_equal "facet.authors.Ann Lee", panel([ 3 ]).people[:values].sole[:filter]
  end

  def test_what_is_chosen_comes_first_and_is_not_listed_again
    values = panel([ 1, 2 ], "f=facet.authors.L+T+Ptomey").people[:values]

    assert_equal [ [ "L T Ptomey", 2, true ], [ "Joseph Donnelly", 2, false ] ], values.map { it.values_at(:name, :count, :on) }
  end

  def test_affiliations_that_differ_in_marks_are_one_line
    values = panel([ 1, 2, 3 ]).institutions[:values]

    assert_equal [ [ "Oslo", 3 ], [ "University of Oslo, Norway", 2 ], [ "University of Kansas", 1 ] ], values.map { it.values_at(:name, :count) }
    assert_equal "facet.institution.Oslo", values.first[:filter]
  end

  def test_only_so_many_are_shown_until_more_are_asked_for
    assert_equal [ 1, true ], panel([ 1, 2, 3 ], limit: 1).people.then { [ it[:values].size, it[:more] ] }
    assert_equal [ 3, false ], panel([ 1, 2, 3 ], limit: 1, more: "authors").people.then { [ it[:values].size, it[:more] ] }
  end

  def test_words_find_a_name_or_an_institution
    found = panel([ 1, 2, 3 ], find: "oslo")

    assert_empty found.people[:values]
    assert_equal [ [ "oslo", 3, true ], [ "Oslo", 3, nil ] ], found.institutions[:values].first(2).map { it.values_at(:name, :count, :words) }
    assert_equal [ [ "Lauren T Ptomey", 2 ] ], shown(panel([ 1, 2, 3 ], find: "ptomey").people)
    assert_equal "ptomey", panel([ 1 ], find: "ptomy").to_h[:corrected]
  end

  def test_above_the_limit_one_listed_spelling_is_htm_s_count_and_several_are_asked_for
    with_kept(2) do
      shown = panel([ 1 ], whole: false, counted: { "Lauren T Ptomey" => 700, "Ann Lee" => 3 }, left: { "Lauren T Ptomey" => 1200 }).people

      assert_equal [ [ "Lauren T Ptomey", 1200 ], [ "Ann Lee", 3 ] ], shown(shown)
    end
  end

  def test_above_the_limit_spellings_that_htm_listed_are_added_up_unless_a_document_has_both
    with_kept(3) do
      shown = panel([ 1 ], whole: false, counted: { "Lauren T Ptomey" => 7, "L T Ptomey" => 5, "Ann Lee" => 3 }).people

      assert_equal [ [ "Lauren T Ptomey", 12 ], [ "Ann Lee", 3 ] ], shown(shown)
    end
  end

  def test_of_the_whole_collection_a_count_is_the_person_s_documents_and_nothing_is_asked
    with_kept(2) do
      everything = Listed.new(ids: [ 1 ], query: Htmseek::Query.new, whole: false, counted: { "Ann Lee" => 9 }, left: {})

      assert_equal [ [ "Ann Lee", 1 ] ], shown(Htmseek::Authors::Panel.new(everything, authors).people)
    end
  end

  def test_above_the_limit_a_name_that_htm_did_not_list_is_found_and_counted
    with_kept(2) do
      found = panel([ 1 ], whole: false, find: "ann", counted: { "X" => 9, "Y" => 8 }, left: { "Ann Lee" => 4 })

      assert_equal [ [ "Ann Lee", 4 ] ], shown(found.people)
      refute found.people[:unchecked]
    end
  end

  def test_names_that_have_no_document_in_the_set_do_not_end_the_search_for_one_that_has
    firsts = %w[Ada Bea Cal Dot Eve Fay Gus Hal Ian Joy Kim Lou]
    wangs  = Htmseek::Authors.new(firsts.map.with_index(1) { |first, id| paper(id, "#{first} Wang" => nil) })
    left   = firsts.to_h { [ "#{it} Wang", it == "Hal" ? 3 : 0 ] }
    asked  = ->(**options) { with_kept(2) { Htmseek::Authors::Panel.new(set([ 1 ], whole: false, counted: { "X" => 9, "Y" => 8 }, left:), wangs, find: "wang", **options).people } }

    assert_equal [ [ [ "Hal Wang", 3 ] ], false ], asked.().then { [ shown(it), it[:unchecked] ] }
    assert_equal [ [], true ], asked.(one_by_one: 7).then { [ shown(it), it[:unchecked] ] }, "the budget ends before Hal"
  end

  def test_only_so_many_are_counted_one_by_one_and_it_is_said
    with_kept(2) do
      found = panel([ 1 ], whole: false, find: "ann", counted: { "X" => 9, "Y" => 8 }, one_by_one: 0)

      assert_equal [ [], true ], found.people.values_at(:values, :unchecked)
    end
  end

  def test_above_the_limit_words_that_were_typed_are_offered_and_counted
    with_kept(2) do
      found = panel([ 1, 2, 3 ], whole: false, find: "kansas", left: { "kansas" => 7 })

      assert_equal [ [ "kansas", 7 ] ], shown(found.institutions)
      assert found.institutions[:too_many]
      refute found.institutions[:unlisted]
    end
  end

  def test_a_set_that_is_not_listed_but_small_is_said_to_be_so
    assert panel([ 1 ], whole: false, counted: {}).institutions[:unlisted]
  end

  def test_what_a_filter_cannot_hold_is_not_offered_and_is_said
    with_kept(2) do
      values = panel([ 1, 2, 3 ]).institutions

      assert_equal [ "University of Oslo, Norway", "University of Kansas" ], values[:values].map { it[:name] }
      assert_equal 1, values[:large], "three documents say Oslo"
    end
    with_kept(1) { assert_equal 2, panel([ 1, 2, 3 ]).people[:large], "two of the three have two documents" }
  end

  def test_an_affiliation_that_no_address_can_hold_is_said_to_be_left_out
    long = "Institute of #{"very " * 110}long names"
    many = Htmseek::Authors.new([ paper(1, "Ann Lee" => long) ])
    left = Htmseek::Authors::Panel.new(set([ 1 ]), many).institutions

    assert_equal [ [], 1 ], left.values_at(:values, :long)
  end
end
