# frozen_string_literal: true

require_relative "../../htmseek/test_helper"

# What the panel counts, over a set that is made up: no database
class AuthorsPanelTest < Minitest::Test
  # A result set as far as the panel looks at it
  Listed = Data.define(:ids, :query, :whole, :counted) do
    def complete?   = whole
    def total       = ids.size
    def suggestions = []
    def facets(by:) = { metadata: { "authors" => counted } }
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

  def set(ids, string = "", whole: true, counted: {}) = Listed.new(ids:, query: Htmseek::Query.read(string), whole:, counted:)

  def panel(ids, string = "", whole: true, counted: {}, **) = Htmseek::Authors::Panel.new(set(ids, string, whole:, counted:), authors, **)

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

  def test_a_set_that_is_not_listed_counts_htm_s_spellings_together_and_no_institution
    larger = panel([ 1 ], whole: false, counted: { "Lauren T Ptomey" => 700, "L T Ptomey" => 500, "Ann Lee" => 3 })

    assert_equal [ [ "Lauren T Ptomey", 1200 ], [ "Ann Lee", 3 ] ], shown(larger.people)
    assert_equal({ values: [], more: false, too_many: true }, larger.institutions)
    assert larger.to_h[:too_many]
  end
end
