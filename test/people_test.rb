# frozen_string_literal: true

require_relative "../../htmseek/test_helper"

# Which names are one person, and who writes together
class AuthorsPeopleTest < Minitest::Test
  People  = Htmseek::Authors::People
  Article = Data.define(:id, :date, :title, :authors)

  def test_spellings_of_a_name_are_one_person_when_they_share_a_co_author
    full = People.persons([ [ "Lauren T Ptomey", "Joseph Donnelly" ], [ "L T Ptomey", "J E Donnelly" ], [ "L Ptomey", "Ann Lee" ] ])

    assert_equal "Lauren T Ptomey", full["L T Ptomey"]
    assert_equal "L Ptomey", full["L Ptomey"]
  end

  def test_different_people_with_one_surname_stay_apart
    refute People.same?("Xiuqi Ma", "Anjun Ma")
    refute People.same?("Yi Jiang", "Yulin Jiang")
    assert People.same?("Joaquín M Espinosa", "Joaquin Espinosa")
    assert People.same?("F Nienke Boonstra", "Nienke Boonstra")
    assert_equal "de Weger", People.family("Christine de Weger")
  end

  def test_a_team_is_linked_through_shared_authors
    articles = [ %w[A\ One B\ Two], %w[B\ Two C\ Three], %w[C\ Three], %w[D\ Four] ].each_with_index
                                                                               .map { |authors, at| Article.new(id: at, date: Date.new(2020, 1, 9 - at), title: "", authors:) }
    teams = People.teams(articles)

    assert_equal [ [ 2, 1, 0 ], [ 3 ] ], teams[:teams].map { |team| team[:articles].map { it[:id] } }
    assert_equal 4, teams[:authors]
  end

  def test_each_name_is_beside_the_keys_of_the_others
    assert_equal({ "Ann Lee" => [ "chen b", "ray c" ], "Bo Chen" => [ "lee a" ], "Cy Ray" => [ "lee a" ] },
                 People.beside([ [ "Ann Lee", "Bo Chen" ], [ "Ann Lee", "Cy Ray" ] ]))
  end

  def test_given_names
    assert People.same_given?("ann", "a")
    refute People.same_given?("ann", "amy")
    assert People.left_out_in_front?(%w[nienke], %w[f nienke])
    refute People.left_out_in_front?(%w[n], %w[f n])
  end

  def test_joining_moves_every_member
    group = { 1 => [ 1 ], 2 => [ 2, 3 ] }.then { { 1 => it[1], 2 => it[2], 3 => it[2] } }
    People.join(group, group[1], group[2])

    assert_equal [ [ 1, 2, 3 ] ], group.values.uniq(&:object_id)
  end
end
# What names cost
class AuthorsPeopleTimeTest < Minitest::Test
  People  = Htmseek::Authors::People
  Writing = Htmseek::Authors::Teams::Writing

  # @return [Array<Integer>] for each name, how many full names it was compared with while the block ran
  def compared
    sizes = []
    alike = People.method(:alike)
    counting = ->(name, full_names, *rest) { sizes << full_names.size and alike.call(name, full_names, *rest) }
    People.stub(:alike, counting) { yield }
    sizes
  end

  # 1,000 documents of 50 authors, and 20 surnames among 50,000 names that all may be short for one another.
  # The comparisons are counted, as the clock of a busy machine says little; it only guards against all pairs
  def test_the_worst_case_compares_each_name_with_few_others
    documents = Array.new(1_000) do |at|
      names = Array.new(50) { |place| "A#{at * 50 + place} Name#{place % 20}" }
      Writing.new(id: at, date: Date.new(2000), title: "", authors: names)
    end
    found, started = nil, Process.clock_gettime(Process::CLOCK_MONOTONIC)
    sizes = compared { found = Htmseek::Authors::Teams.of(documents) }

    assert_operator Process.clock_gettime(Process::CLOCK_MONOTONIC) - started, :<, 5
    assert_equal 50_000, sizes.size
    assert_operator sizes.max, :<=, 2 * People::MOST_ALIKE
    assert_operator sizes.sum, :<=, 100 * sizes.size
    assert_equal 1_000, found[:dated]
  end

  def test_a_short_name_is_compared_with_the_longest_of_those_it_may_be
    full  = Array.new(People::MOST_ALIKE + 5) { |at| "Ann#{format("%02d", at)} Lee" }
    found = People.persons([ *full.map { [ it, "Bo Chen" ] }, [ "A Lee", "Bo Chen" ] ])

    assert_equal "A Lee", found["A Lee"] # several may be meant: it stays as written
  end

  # +size+ full names with one surname and initial, of which "A Zed Lee" can be "Amy Zed Lee" only
  def persons_of_a_group(size)
    full = [ "Amy Zed Lee", *Array.new(size - 1) { |at| "Abe#{format("%02d", at)} Kay Lee" } ]
    People.persons([ *full, "A Zed Lee" ].map { [ it, "Bo Chen" ] })
  end

  def test_a_short_name_is_merged_within_a_group_at_the_limit
    assert_equal "Amy Zed Lee", persons_of_a_group(People::MOST_ALIKE)["A Zed Lee"]
  end

  def test_a_short_name_stays_as_written_in_a_group_over_the_limit
    assert_equal "A Zed Lee", persons_of_a_group(People::MOST_ALIKE + 1)["A Zed Lee"]
  end

  # Comparing is what takes the time, so the given names of a name are taken apart once, not for each comparison
  def test_the_given_names_of_a_name_are_taken_apart_once
    names = ("a".."t").map { "Án#{it}a Ölsen" }
    taken = Hash.new(0)
    given = People.method(:given)
    People.stub(:given, ->(name) { taken[name] += 1 and given.call(name) }) do
      People.one_person_each(names, names.to_h { [ it, [ "zed c" ] ].then { |name, others| [ name, others.to_set ] } })
    end

    assert_equal names.to_h { [ it, 1 ] }, taken
  end

  def test_a_given_name_left_out_in_front_is_still_found
    found = People.persons([ [ "F Nienke Boonstra", "Bo Chen" ], [ "Nienke Boonstra", "Bo Chen" ] ])

    assert_equal "F Nienke Boonstra", found["Nienke Boonstra"]
  end
end
