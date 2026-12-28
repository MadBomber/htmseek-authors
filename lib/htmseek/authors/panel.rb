# frozen_string_literal: true

module Htmseek
  class Authors
    # The authors and institutions of a result set, as the panel shows them. The
    # number at each is how many documents there are after choosing it.
    #
    # Of a set that is listed in full both are counted over its documents. Of a
    # larger one the authors are HTM's counts, and no institution can be counted:
    # there is no list of the documents to look through.
    class Panel
      MORE       = 100 # of one list, when somebody asks for more
      CANDIDATES = 50  # affiliations at least whose documents are counted

      # @param set [ResultSet]
      # @param authors [Authors] of the set's collection
      # @param find [String, nil] only those whose name has these words
      # @param more [String, nil] "authors" or "institutions": that list is the long one
      # @param limit [Integer] how many are shown otherwise
      def initialize(set, authors, find: nil, more: nil, limit: 6)
        @set     = set
        @authors = authors
        @found   = (authors.find(find) if find)
        @more    = more
        @limit   = limit
      end

      # @return [Hash]
      def to_h
        { corrected: (@found.words.join(" ") if @found&.corrected), limit: ResultSet::KEPT, too_many: !ids,
          suggestions: ids ? [] : @set.suggestions.map(&:to_h), authors: people, institutions: }
      end

      # @return [Hash] values:, the chosen ones first, and more:
      def people
        chosen = chosen("authors")
        taken  = chosen.map { name_of(it[:name]) }
        list("authors", chosen, person_counts.reject { |name, _| taken.include?(name) }.map { |name, count| row("authors", name, name, count) })
      end

      # @return [Hash] as people, and too_many: they cannot be counted
      def institutions
        chosen = chosen("institution")
        return { values: chosen, more: false, too_many: true } unless ids

        taken = chosen.map { key_of(it[:name]) }
        rows  = [ *words_row, *affiliation_rows ].reject { taken.include?(key_of(it[:name])) }
        { **list("institutions", chosen, rows), too_many: false }
      end

      private

      # @return [Set<Integer>, nil] the documents of the set; nil when they are not all listed
      def ids = defined?(@ids) ? @ids : @ids = (@set.ids.to_set if @set.complete?)

      def shown(name) = @more == name ? MORE : @limit

      def list(name, chosen, rows)
        rows = rows.compact
        { values: chosen + rows.first(shown(name)), more: rows.size > shown(name) }
      end

      # What the search is narrowed by already: every document of the set has it
      def chosen(key) = @set.query.filters_of(:facet, key).map { { name: it.value, count: @set.total, filter: it.to_s, on: true } }

      # @return [Hash, nil] nil when an address cannot say it
      def row(key, value, name, count)
        filter = Query::Filter.new(kind: :facet, key:, value:)
        { name:, count:, filter: filter.to_s, on: false } if filter.readable?
      end

      # @return [String] the one name of who is written like that
      def name_of(spelling) = @authors.person(spelling)&.name || spelling

      # @return [Array<String>] what tells two affiliations apart
      def key_of(text) = Authors.wanted(text).uniq.sort

      # @return [Array<Array(String, Integer)>] each person and documents, the most first
      def person_counts
        counts = ids ? counted_here : counted_by_htm
        counts = counts.slice(*@found.people.map(&:name)) if @found
        counts.select { |_, count| count.positive? }.sort_by { |name, count| [ -count, name ] }
      end

      def counted_here = @authors.people.to_h { |person| [ person.name, person.article_ids.count { ids.include?(it) } ] }

      # HTM counts each spelling by itself
      def counted_by_htm
        counts = @set.facets(by: { metadata: { "authors" => { limit: ResultSet::KEPT } } })[:metadata].fetch("authors")
        counts.each_with_object(Hash.new(0)) { |(spelling, count), all| all[name_of(spelling.to_s)] += count }
      end

      # The institution of the words that were typed, however its affiliations are written
      def words_row
        return [] unless @found && @found.places.any?

        words = @found.words.join(" ")
        count = count_of(words)
        count.positive? ? [ row("institution", words, words, count)&.merge(words: true) ] : []
      end

      def count_of(text) = @authors.institution_ids(text).to_a.count { ids.include?(it) }

      # @return [Array<Hash>] the affiliations of the set's documents as they are written, the most first
      def affiliation_rows
        rows = candidates.map { |text| row("institution", text, text, count_of(text)) }.compact
        rows.sort_by { [ -it[:count], it[:name] ] }
      end

      # Counting is by words, so it is done for those only that are given most often as they are
      #
      # @return [Array<String>] one writing of each, the commonest
      def candidates
        given = @authors.affiliations.filter_map do |text, documents|
          here = documents.count { ids.include?(it) }
          [ text, documents.select { ids.include?(it) } ] if here.positive? && (!@found || @found.places.include?(text))
        end
        alike = given.group_by { |text, _| key_of(text) }.except([]).values
        ranked = alike.map { |same| [ same.min_by { |text, documents| [ -documents.size, text ] }.first, same.flat_map(&:last).uniq.size ] }
        ranked.sort_by { |text, size| [ -size, text ] }.first([ shown("institutions") * 2, CANDIDATES ].max).map(&:first)
      end
    end
  end
end
