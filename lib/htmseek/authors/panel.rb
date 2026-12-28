# frozen_string_literal: true

module Htmseek
  class Authors
    # The authors and institutions of a result set, as the panel shows them. The
    # number at each is how many documents there are after choosing it, see Tally.
    class Panel
      MORE       = 100 # of one list, when somebody asks for more
      CANDIDATES = 50  # affiliations at least whose documents are counted

      # @param set [ResultSet]
      # @param authors [Authors] of the set's collection
      # @param find [String, nil] only those whose name has these words
      # @param more [String, nil] "authors" or "institutions": that list is the long one
      # @param limit [Integer] how many are shown otherwise
      def initialize(set, authors, find: nil, more: nil, limit: 6)
        @set   = set
        @found = (authors.find(find) if find)
        @tally = Tally.new(set, authors)
        @shown = Hash.new(limit).merge(more.to_s => MORE)
      end

      # @return [Hash]
      def to_h
        listed = @tally.listed?
        { corrected: (@found.words.join(" ") if @found&.corrected), limit: ResultSet::KEPT, too_many: !listed,
          suggestions: listed ? [] : @set.suggestions.map(&:to_h), authors: people, institutions: }
      end

      # @return [Hash] values:, the chosen ones first, and more:
      def people
        chosen = chosen("authors")
        taken  = chosen.map { @tally.name_of(it[:name]) }
        rows   = found_people.reject { |name, _| taken.include?(name) }.map { |name, count| row("authors", name, count) }
        Panel.list(chosen, rows, @shown["authors"])
      end

      # @return [Hash] as people, and too_many: they cannot be counted
      def institutions
        chosen = chosen("institution")
        return { values: chosen, more: false, too_many: true } unless @tally.listed?

        taken = chosen.map(&Panel.method(:key))
        rows  = [ *words_row, *affiliation_rows ].reject { taken.include?(Panel.key(it)) }
        { **Panel.list(chosen, rows, @shown["institutions"]), too_many: false }
      end

      # @param rows [Array<Hash, nil>] those that are not chosen
      # @return [Hash] values: and more:
      def self.list(chosen, rows, limit)
        rows = rows.compact
        { values: chosen + rows.first(limit), more: rows.size > limit }
      end

      # @return [Array<String>] what tells two affiliations apart
      def self.key(row) = Authors.wanted(row[:name]).uniq.sort

      private

      # What the search is narrowed by already: every document of the set has it
      def chosen(key) = @set.query.filters_of(:facet, key).map { { name: it.value, count: @set.total, filter: it.to_s, on: true } }

      # @return [Hash, nil] nil when an address cannot say it
      def row(key, name, count)
        filter = Query::Filter.new(kind: :facet, key:, value: name)
        { name:, count:, filter: filter.to_s, on: false } if filter.readable?
      end

      # @return [Array<Array(String, Integer)>] those of the words, when some were typed
      def found_people
        counts = @tally.people
        return counts unless @found

        names = @found.people.map(&:name).to_set
        counts.select { |name, _| names.include?(name) }
      end

      # The institution of the words that were typed, however its affiliations are written
      def words_row
        return [] unless @found && @found.places.any?

        words = @found.words.join(" ")
        count = @tally.institution(words)
        count.positive? ? [ row("institution", words, count)&.merge(words: true) ].compact : []
      end

      # @return [Array<Hash>] the affiliations of the set's documents as they are written, the most first
      def affiliation_rows
        texts = @tally.affiliations(@found&.places, [ @shown["institutions"] * 2, CANDIDATES ].max)
        rows  = texts.filter_map { row("institution", it, @tally.institution(it)) }
        rows.sort_by { [ -it[:count], it[:name] ] }
      end
    end
  end
end
