# frozen_string_literal: true

module Htmseek
  class Authors
    # The authors and institutions of a result set, as the panel shows them. The
    # number at each is how many documents there are after choosing it, see Tally.
    class Panel
      MORE       = 100 # of one list, when somebody asks for more
      CANDIDATES = 50  # affiliations at least whose documents are counted

      # An institution before it is a line. count: nil when no filter holds it; words: whether these were typed
      Place = Data.define(:name, :count, :words) do
        # @param line [Hash, nil] of the panel
        # @return [Hash, nil] the line, which says when these were typed
        def marked(line) = words ? line&.merge(words: true) : line
      end

      # @param set [ResultSet]
      # @param authors [Authors] of the set's collection
      # @param find [String, nil] only those whose name has these words
      # @param more [String, nil] "authors" or "institutions": that list is the long one
      # @param limit [Integer] how many are shown otherwise
      # @param queries [Integer] see Unlisted::QUERIES
      def initialize(set, authors, find: nil, more: nil, limit: 6, queries: Unlisted::QUERIES)
        @set   = set
        @found = (authors.find(find) if find)
        @tally = Tally.new(set, authors, queries:)
        @shown = Hash.new(limit).merge(more.to_s => MORE)
      end

      # @return [Hash]
      def to_h
        listed = @tally.listed?
        { corrected: (@found.words.join(" ") if @found&.corrected), limit: ResultSet::KEPT, too_many: !listed,
          suggestions: listed ? [] : @set.suggestions.map(&:to_h), authors: people, institutions: }
      end

      # @return [Hash] values:, the chosen ones first, more:, large: who cannot be chosen, and unchecked:
      def people
        chosen  = chosen("authors")
        shown   = @shown["authors"]
        taken   = chosen.map { @tally.name_of(it[:name]) }
        counted = @tally.people(@found&.people, shown + taken.size + 1)
        { **Panel.list(chosen, offered(counted, taken), shown), large: refused(counted, taken), unchecked: counted.unchecked }
      end

      # @return [Hash] values: and more:; too_many: they cannot be counted, unlisted: although they are few;
      #   large: and long: how many are left out, as no filter holds them or no address can say them; unchecked:
      #   what was typed was not counted
      def institutions
        places, large = [ *words_place, *affiliation_places ].partition(&:count)
        rows = places.select { it.count.positive? }.map { |place| place.marked(row("institution", place.name, place.count)) }
        { **institution_list(rows.compact), **uncounted, large: large.size, long: rows.count(nil) }
      end

      # @param rows [Array<Hash>] those that are not chosen
      # @return [Hash] values: and more:
      def self.list(chosen, rows, limit) = { values: chosen + rows.first(limit), more: rows.size > limit }

      # @return [Array<String>] what tells two affiliations apart
      def self.key(row) = Authors.wanted(row[:name]).uniq.sort

      private

      # @return [Array<Hash>] the lines of those who can be chosen and are not
      def offered(counted, taken)
        counted.rows.reject { |name, _| taken.include?(name) }.filter_map { |name, count| row("authors", name, count)&.merge(least(counted, name)) }
      end

      # @return [Array<Hash>] who has more documents than a filter holds, with the number of those of the set
      def refused(counted, taken)
        counted.left_out.reject { |name, _| taken.include?(name) }.first(MORE).map { |name, count| { name:, count:, **least(counted, name) } }
      end

      def least(counted, name) = counted.least.include?(name) ? { least: true } : {}

      def institution_list(rows)
        chosen = chosen("institution")
        taken  = chosen.map(&Panel.method(:key))
        Panel.list(chosen, rows.reject { taken.include?(Panel.key(it)) }, @shown["institutions"])
      end

      def uncounted
        unlisted = !@tally.listed?
        { too_many: unlisted, unlisted: unlisted && @set.total <= ResultSet::KEPT, unchecked: @tally.unasked? && typed? }
      end

      # What the search is narrowed by already: every document of the set has it. The total of a set that has
      # more documents than HTM was asked about is the least there is
      def chosen(key)
        total = { count: @set.total, **(@set.exact? ? {} : { least: true }) }
        @set.query.filters_of(:facet, key).map { { name: it.value, **total, filter: it.to_s, on: true } }
      end

      # @return [Hash, nil] nil when an address cannot say it
      def row(key, name, count)
        filter = Query::Filter.new(kind: :facet, key:, value: name)
        { name:, count:, filter: filter.to_s, on: false } if filter.readable?
      end

      def typed? = !!@found && @found.places.any?

      # The institution of the words that were typed, however its affiliations are written
      def words_place
        return [] unless typed? && !@tally.unasked?

        words = @found.words.join(" ")
        [ Place.new(name: words, count: @tally.institution(words), words: true) ]
      end

      # @return [Array<Place>] the affiliations of the set's documents as they are written, the most first
      def affiliation_places
        return [] unless @tally.listed?

        texts  = @tally.affiliations(@found&.places, [ @shown["institutions"] * 2, CANDIDATES ].max)
        places = texts.map { Place.new(name: it, count: @tally.institution(it), words: false) }
        places.sort_by { [ -it.count.to_i, it.name ] }
      end
    end
  end
end
