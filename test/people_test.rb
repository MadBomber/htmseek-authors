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
