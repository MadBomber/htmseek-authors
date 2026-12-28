# frozen_string_literal: true

module Htmseek
  class Authors
    # Where the authors work, as they wrote it, and the documents that say so
    class Affiliations
      # @param people [Array<Person>]
      def initialize(people)
        pairs  = people.flat_map { it.places.to_a }.flat_map { |id, texts| texts.product([ id ]) }
        @given = pairs.group_by(&:first).transform_values { it.map(&:last).uniq }
        @words = @given.keys.to_h { [ it, Authors.words(it) ] }
      end

      # @return [Hash{String => Array<Integer>}] each affiliation and its documents
      def to_h = @given

      # @return [Array<String>] all words of all of them
      def words = @words.values.flatten

      # @param how [Symbol] :== or :start_with?
      # @return [Array<String>] the affiliations that have all of the words
      def that_fit(words, how) = @words.select { |_, text| Authors.fits?(text, words, how) }.keys

      # @return [Array<Integer>] the documents of those with whole words, else with beginnings of them
      def documents(words)
        texts = that_fit(words, :==)
        texts = that_fit(words, :start_with?) if texts.empty?
        texts.flat_map { @given[it] }.uniq.sort
      end
    end
  end
end
