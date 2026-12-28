# frozen_string_literal: true

module Htmseek
  class Authors
    # Which of many lists of words have the words that are looked for, without going through all of them
    class Index
      NONE = Set.new.freeze

      # @param words_of [Hash{Object => Array<String>}] the words of each thing
      def initialize(words_of)
        @having = {}
        words_of.each { |key, words| words.each { (@having[it] ||= Set.new) << key } }
        @words = @having.keys.sort
      end

      # @return [Array<String>] all words there are, sorted
      attr_reader :words

      # @return [Boolean]
      def word?(word) = @having.key?(word)

      # @param how [Symbol] :== for whole words, :start_with? for beginnings
      # @return [Array<Object>] the keys of the things that have all of the words
      def fitting(wanted, how)
        fewest, *others = wanted.uniq.map { how == :== ? @having.fetch(it, NONE) : beginning(it) }.sort_by(&:size)
        fewest.to_a.select { |key| others.all? { it.include?(key) } }
      end

      private

      # @return [Set] the things with a word that begins so
      def beginning(start)
        from = @words.bsearch_index { it >= start } || @words.size
        (from...@words.size).each_with_object(Set.new) do |at, found|
          break found unless @words[at].start_with?(start)

          found.merge(@having[@words[at]])
        end
      end
    end
  end
end
