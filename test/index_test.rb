# frozen_string_literal: true

require_relative "../../htmseek/test_helper"

# Which of many lists of words have the words that are looked for
class AuthorsIndexTest < Minitest::Test
  def index = @index ||= Htmseek::Authors::Index.new("a" => %w[university of oslo], "b" => %w[oslo hospital], "c" => %w[university college])

  def test_all_words_whole
    assert_equal %w[a b], index.fitting(%w[oslo], :whole_word)
    assert_equal %w[a], index.fitting(%w[oslo university], :whole_word)
    assert_empty index.fitting(%w[oslo college], :whole_word)
    assert_empty index.fitting(%w[osl], :whole_word)
  end

  def test_all_words_by_their_beginnings
    assert_equal %w[a b], index.fitting(%w[osl], :beginning)
    assert_equal %w[a c], index.fitting(%w[univ], :beginning)
    assert_empty index.fitting(%w[zz], :beginning)
  end

  def test_which_words_there_are
    assert index.word?("college")
    refute index.word?("coll")
    assert_equal %w[college hospital of oslo university], index.words
  end
end
