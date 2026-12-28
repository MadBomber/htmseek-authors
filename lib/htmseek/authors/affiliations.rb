# frozen_string_literal: true

module Htmseek
  class Authors
    # Where the authors work, as they wrote it, and the documents that say so
    class Affiliations
      # @param people [Array<Person>]
      def initialize(people)
        pairs  = people.flat_map { it.places.to_a }.flat_map { |id, texts| texts.product([ id ]) }
        @given = pairs.group_by(&:first).transform_values { it.map(&:last).uniq }
        @index = Index.new(@given.keys.to_h { [ it, Authors.words(it) ] })
      end

      # @return [Hash{String => Array<Integer>}] each affiliation and its documents
      def to_h = @given

      # @return [Array<String>] all words of all of them
      def words = @index.words

      # @return [Boolean]
      def word?(word) = @index.word?(word)

      # @param how [Symbol] see Index#fitting
      # @return [Array<String>] the affiliations that have all of the words
      def that_fit(wanted, how) = @index.fitting(wanted, how)

      # @return [Array<Integer>] the documents of those with whole words, else with beginnings of them
      def documents(wanted)
        texts = that_fit(wanted, :whole_word)
        texts = that_fit(wanted, :beginning) if texts.empty?
        texts.flat_map { @given[it] }.uniq.sort
      end
    end
  end
end
