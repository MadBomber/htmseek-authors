# frozen_string_literal: true

require "did_you_mean"

module Htmseek
  class Authors
    # What may have been meant by words that nothing has. It takes time for every word and every way to put
    # the guesses together, and a visitor may ask for it, so all three are bounded.
    class Spelling
      GUESSES   = 4  # corrections tried for one word
      CORRECTED = 3  # misspelled words at most; with more nothing is corrected
      TRIED     = 10 # ways to put the guesses together

      # @param indexes [Array<#words, #word?>] what is known
      def initialize(indexes)
        @indexes = indexes
      end

      # @param words [Array<String>] of which some are not known
      # @return [Array<Array<String>>] the words with those replaced by known ones, the likeliest first
      def guesses(words)
        unknown = words.uniq.reject { known?(it) }
        return [] if unknown.empty? || unknown.size > CORRECTED

        first, *rest = words.map { unknown.include?(it) ? spelled(it).each_with_index.to_a : [ [ it, 0 ] ] }
        ways = first.product(*rest).sort_by { |way| way.sum(&:last) }.first(TRIED)
        ways.map { |way| way.map(&:first) } - [ words ]
      end

      private

      def known?(word) = @indexes.any? { it.word?(word) }

      # @return [Array<String>] the known words that may be meant; the word itself when there is none
      def spelled(word)
        size = word.size
        near = by_length.values_at(*(size - 2..size + 2)).compact.flatten
        DidYouMean::SpellChecker.new(dictionary: near).correct(word).first(GUESSES).presence || [ word ]
      end

      def by_length = @by_length ||= @indexes.flat_map(&:words).uniq.group_by(&:size)
    end
  end
end
