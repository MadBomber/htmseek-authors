# frozen_string_literal: true

require_relative "../../htmseek/test_helper"
require_relative "support/kept"

# What the panel counts, over a set that is made up: no database
class AuthorsPanelTest < Minitest::Test
  include SmallKept

  # A result set as far as the panel looks at it. inside: its documents, for a question by document_id;
  # left: filter => how many documents are left by it; asked: what was asked beside the spellings; cut: whether
  # there are more documents than it has
  Listed = Data.define(:ids, :query, :whole, :counted, :left, :inside, :capped, :asked, :cut) do
    def complete?    = whole
    def exact?       = !cut
    def total        = ids.size
    def suggestions  = []

    def facets(by:)
      return narrowed_total if by.empty?
      return { metadata: { "authors" => counted }, total_is: (capped ? :capped : :exact), capped: [] } unless by[:metadata].key?("document_id")

      asked << :documents
      { metadata: { "document_id" => (query.filters_of(:only).last.documents & inside).to_h { [ it.to_s, 1 ] } } }
    end

    def narrowed_total
      asked << :total
      { total: left.fetch(query.filters.last.value) }
    end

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
  def set(ids, string = "", whole: true, counted: {}, left: {}, inside: [], capped: false, asked: [], cut: false)
    string = "y=2000-" if string.empty? && !whole
    Listed.new(ids:, query: Htmseek::Query.read(string), whole:, counted:, left:, inside:, capped:, asked:, cut:)
  end

  def panel(ids, string = "", of: authors, whole: true, counted: {}, left: {}, inside: [], capped: false, asked: [], cut: false, **)
    Htmseek::Authors::Panel.new(set(ids, string, whole:, counted:, left:, inside:, capped:, asked:, cut:), of, **)
  end

  # Lauren T Ptomey is named twice by the third document; the co-author tells that the spellings are one person
  def twice
    @twice ||= Htmseek::Authors.new([
      paper(1, "Lauren T Ptomey" => nil, "Joseph Donnelly" => nil),
      paper(2, "L T Ptomey" => nil, "Joseph Donnelly" => nil),
      paper(3, "Lauren T Ptomey" => nil, "L T Ptomey" => nil, "Joseph Donnelly" => nil)
    ])
  end

  SPELLINGS = { "Lauren T Ptomey" => 2, "L T Ptomey" => 2, "Joseph Donnelly" => 3 }.freeze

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

  def test_above_the_limit_a_spelling_that_htm_did_not_list_is_counted_over_the_documents
    with_kept(2) do
      found = panel([ 1 ], whole: false, counted: { "Lauren T Ptomey" => 700, "Ann Lee" => 3 }, inside: [ 1, 2, 3 ]).people

      assert_equal [ [ "Ann Lee", 3 ], [ "Lauren T Ptomey", 2 ] ], shown(found)
    end
  end

  def test_those_who_are_named_twice_cost_one_question_by_their_documents
    asked = []
    with_kept(3) do
      found = panel([ 1 ], of: twice, whole: false, counted: SPELLINGS, inside: [ 1, 2, 3 ], asked:).people

      assert_equal [ [ "Joseph Donnelly", 3 ], [ "Lauren T Ptomey", 3 ] ], shown(found)
    end
    assert_equal [ :documents ], asked
  end

  def test_with_search_by_meaning_what_htm_says_is_a_minimum_and_nothing_more_is_asked
    asked = []
    with_kept(3) do
      found = panel([ 1 ], "q=shade&m=1&y=2000-", of: twice, whole: false, counted: SPELLINGS, capped: true, asked:).people

      assert_equal [ [ "Joseph Donnelly", 3, true ], [ "Lauren T Ptomey", 3, true ] ], found[:values].map { it.values_at(:name, :count, :least) }
    end
    assert_empty asked
  end

  def test_with_search_by_meaning_typed_words_are_not_counted_and_it_is_said
    asked = []
    with_kept(2) do
      found = panel([ 1 ], "q=shade&m=1&y=2000-", whole: false, find: "kansas", counted: {}, asked:).institutions

      assert_equal [ [], 0, true ], found.values_at(:values, :large, :unchecked)
    end
    assert_empty asked
  end

  def test_above_the_limit_spellings_that_htm_listed_are_added_up_unless_a_document_has_both
    with_kept(3) do
      shown = panel([ 1 ], whole: false, counted: { "Lauren T Ptomey" => 7, "L T Ptomey" => 5, "Ann Lee" => 3 }).people

      assert_equal [ [ "Lauren T Ptomey", 12 ], [ "Ann Lee", 3 ] ], shown(shown)
    end
  end

  def test_of_the_whole_collection_a_count_is_the_person_s_documents_and_nothing_is_asked
    with_kept(2) do
      everything = set([ 1 ], whole: false, counted: { "Ann Lee" => 9 }).with(query: Htmseek::Query.new)

      assert_equal [ [ "Ann Lee", 1 ] ], shown(Htmseek::Authors::Panel.new(everything, authors).people)
    end
  end

  def test_above_the_limit_a_name_that_htm_did_not_list_is_found_and_counted
    with_kept(2) do
      found = panel([ 1 ], whole: false, find: "ann", counted: { "X" => 9, "Y" => 8 }, inside: [ 3 ]).people

      assert_equal [ [ "Ann Lee", 1 ] ], shown(found)
      refute found[:unchecked]
    end
  end

  def test_names_that_have_no_document_in_the_set_do_not_end_the_search_for_one_that_has
    firsts = %w[Ada Bea Cal Dot Eve Fay Gus Hal Ian Joy Kim Lou]
    wangs  = Htmseek::Authors.new(firsts.map.with_index(1) { |first, id| paper(id, "#{first} Wang" => nil) })
    others = ("A".."H").to_h { [ it, 9 ] }
    asked  = ->(**options) { with_kept(8) { panel([ 1 ], of: wangs, whole: false, find: "wang", counted: others, inside: [ 8 ], **options).people } }

    assert_equal [ [ [ "Hal Wang", 1 ] ], false ], asked.().then { [ shown(it), it[:unchecked] ] }
    assert_equal [ [], true ], asked.(queries: 1).then { [ shown(it), it[:unchecked] ] }, "the budget ends before Hal"
  end

  # People of one surname, each with so many documents of their own; HTM lists none of their spellings
  def wangs(sizes)
    id = 0
    Htmseek::Authors.new(sizes.flat_map { |first, size| Array.new(size) { paper(id += 1, "#{first} Wang" => nil) } })
  end

  def others(kept) = ("A".."Z").first(kept).to_h { [ it, 9 ] }

  def test_who_was_skipped_is_said_although_the_list_is_full
    with_kept(4) do
      found = panel([ 1 ], of: wangs("Ada" => 3, "Bea" => 3, "Cal" => 1), whole: false, find: "wang", counted: others(4),
                    inside: (1..7).to_a, limit: 1, queries: 1).people

      assert_equal [ [ [ "Ada Wang", 3 ] ], true ], [ shown(found), found[:more] ], "Cal fills the list, Bea did not fit what is asked"
      assert found[:unchecked]
    end
  end

  def test_who_can_be_chosen_is_asked_about_before_who_cannot
    with_kept(2) do
      found = panel([ 1 ], of: wangs("Ada" => 3, "Bea" => 2, "Cal" => 2), whole: false, find: "wang", counted: others(2),
                    inside: (1..7).to_a, queries: 2).people

      assert_equal [ [ "Bea Wang", 2 ], [ "Cal Wang", 2 ] ], shown(found)
      assert_equal [ [], true ], found.values_at(:large, :unchecked), "nothing is left to ask about Ada, and it is said"
    end
  end

  def test_who_cannot_be_chosen_is_counted_with_what_is_left_to_ask
    with_kept(2) do
      found = panel([ 1 ], of: wangs("Ada" => 3, "Bea" => 2, "Cal" => 2), whole: false, find: "wang", counted: others(2),
                    inside: [ 1, 2, 4, 6 ], queries: 4).people

      assert_equal [ [ "Bea Wang", 1 ], [ "Cal Wang", 1 ] ], shown(found)
      assert_equal [ [ { name: "Ada Wang", count: 2 } ], false ], found.values_at(:large, :unchecked)
    end
  end

  def test_who_cannot_be_chosen_and_comes_after_all_that_are_shown_is_not_asked_about
    asked = []
    with_kept(2) do
      found = panel([ 1 ], of: wangs("Bea" => 2, "Cal" => 2, "Zoe" => 3), whole: false, find: "wang", inside: (1..7).to_a, limit: 0,
                    counted: { "Bea Wang" => 2, "Y" => 8 }, asked:).people

      assert_equal [ [], true, [], false ], found.values_at(:values, :more, :large, :unchecked)
    end
    assert_empty asked
  end

  def test_of_a_set_that_is_cut_short_every_number_is_a_minimum
    with_kept(2) do
      found = panel([ 1 ], "f=facet.authors.Joseph+Donnelly", of: twice, whole: false, counted: SPELLINGS, inside: [ 1, 3 ], cut: true).people

      assert_equal [ [ "Joseph Donnelly", 1, true, true ] ], found[:values].map { it.values_at(:name, :count, :on, :least) }
      assert_equal [ { name: "Lauren T Ptomey", count: 3, least: true } ], found[:large]
    end
    with_kept(3) do
      found = panel([ 1 ], of: twice, whole: false, counted: SPELLINGS, inside: [ 1, 2, 3 ]).people

      assert_equal [ nil, nil ], found[:values].map { it[:least] }, "what is counted over all of a set is its number"
    end
  end

  def test_only_so_much_is_asked_and_it_is_said
    with_kept(2) do
      found = panel([ 1 ], whole: false, find: "ann", counted: { "X" => 9, "Y" => 8 }, queries: 0)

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
  end

  def test_who_has_more_documents_than_a_filter_holds_is_named_with_the_number
    with_kept(1) do
      found = panel([ 1, 2 ]).people

      assert_equal [ { name: "Joseph Donnelly", count: 2 }, { name: "Lauren T Ptomey", count: 2 } ], found[:large]
      assert_empty found[:values]
    end
  end

  def test_of_a_larger_set_too_who_is_left_out_is_named_with_the_number
    with_kept(3) do
      found = panel([ 1 ], of: twice, whole: false, counted: SPELLINGS, inside: [ 1, 2 ]).people
      assert_empty found[:large], "three documents at most fit a filter here"
    end
    with_kept(2) do
      found = panel([ 1 ], of: twice, whole: false, counted: SPELLINGS, inside: [ 1, 3 ]).people

      assert_equal [ "Joseph Donnelly", "Lauren T Ptomey" ], found[:large].map { it[:name] }
      assert_empty found[:values]
    end
  end

  def test_an_affiliation_that_no_address_can_hold_is_said_to_be_left_out
    long = "Institute of #{"very " * 110}long names"
    many = Htmseek::Authors.new([ paper(1, "Ann Lee" => long) ])
    left = Htmseek::Authors::Panel.new(set([ 1 ]), many).institutions

    assert_equal [ [], 1 ], left.values_at(:values, :long)
  end
end
