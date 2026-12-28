# frozen_string_literal: true

module Htmseek
  class Authors
    # How many documents of a result set have each person and each affiliation: the total after choosing it.
    #
    # Of a set that is listed in full both are counted over its documents. Of another one there is no list to look
    # through: HTM counts the spellings it lists, and what that does not say is asked for name by name.
    #
    # A filter holds as many documents as HTM lists ids. What more documents are of is not to be chosen.
    class Tally
      COUNTED = 20 # names at most that are asked for one by one

      # rows - Array of [ name, documents ], the most first; large - how many were left out as no filter holds
      # them; unchecked - whether some were not counted
      Counted = Data.define(:rows, :large, :unchecked)

      # @param set [ResultSet]
      # @param authors [Authors] of the set's collection
      # @param one_by_one [Integer] see COUNTED
      def initialize(set, authors, one_by_one: COUNTED)
        @set        = set
        @authors    = authors
        @one_by_one = one_by_one
        @ids        = (set.ids.to_set if set.complete?)
      end

      # @return [Boolean] whether the documents of the set are all listed
      def listed? = !@ids.nil?

      # @param among [Array<Person>, nil] only these; nil: anybody
      # @param most [Integer] no more than these have to be counted when the set is not listed
      # @return [Counted]
      def people(among, most) = listed? ? counted_here(among) : counted_by_htm(among, most)

      # @return [String] the one name of who is written like that
      def name_of(spelling) = @authors.person(spelling)&.name || spelling

      # @return [Integer, nil] documents of the set with an affiliation that has these words; nil: too many in
      #   the collection for a filter
      def institution(text)
        documents = @authors.institution_ids(text).to_a
        return unless holds?(documents)

        listed? ? within(documents).size : total_with("institution", text)
      end

      # Counting is by words, so it is done for those only that are given most often as they are
      #
      # @param among [Array<String>, nil] only these affiliations; nil: any
      # @return [Array<String>] one writing of each, the commonest
      def affiliations(among, limit)
        alike  = given(among).group_by { |text, _| Authors.wanted(text).uniq.sort }.except([]).values
        ranked = alike.map { [ Tally.commonest(it), it.flat_map(&:last).uniq.size ] }
        ranked.sort_by { |text, size| [ -size, text ] }.first(limit).map(&:first)
      end

      # @param writings [Array<Array(String, Array<Integer>)>] a text and its documents
      # @return [String] the one of the most documents
      def self.commonest(writings) = writings.min_by { |text, documents| [ -documents.size, text ] }.first

      # @param rows [Array<Array(String, Integer)>]
      # @return [Array<Array(String, Integer)>] the most first
      def self.ranked(rows) = rows.sort_by { |name, count| [ -count, name ] }

      private

      # @return [Boolean] whether a filter can hold these
      def holds?(documents) = documents.size <= ResultSet::KEPT

      def large?(name) = !holds?(@authors.person_ids(name).to_a)

      def within(documents) = documents.select { @ids.include?(it) }

      # @return [Array<Array(String, Array<Integer>)>] the affiliations of the set's documents
      def given(among)
        all = @authors.affiliations.to_h
        all = all.slice(*among) if among
        all.transform_values { within(it) }.reject { |_, documents| documents.empty? }.to_a
      end

      def counted_here(among)
        rows = (among || @authors.people).map { [ it.name, within(it.article_ids).size ] }.select { |_, count| count.positive? }
        large, rows = rows.partition { |name, _| large?(name) }
        Counted.new(rows: Tally.ranked(rows), large: large.size, unchecked: false)
      end

      def counted_by_htm(among, most)
        counts = spelling_counts
        sums   = counts.each_with_object(Hash.new(0)) { |(spelling, count), all| all[name_of(spelling)] += count }
        large, names = (among ? among.map(&:name) : sums.keys).partition { large?(it) }
        names = names.sort_by { [ -sums.fetch(it, 0), -@authors.person_ids(it).to_a.size, it ] }
        one_by_one(names, counts, most).with(large: large.size)
      end

      # @return [Hash{String => Integer}] documents of the spellings that HTM lists
      def spelling_counts
        counts = @set.facets(by: { metadata: { "authors" => { limit: ResultSet::KEPT } } })[:metadata].fetch("authors")
        counts.transform_keys(&:to_s)
      end

      # @return [Counted] of the first of these names that have documents, as many as most
      def one_by_one(names, counts, most)
        left, rows, unchecked = @one_by_one, [], false
        names.each do |name|
          break if rows.size >= most

          count = said(name, counts)
          next unchecked = true if !count && left.zero?

          left -= 1 unless count
          rows << [ name, count || total_with("authors", name) ]
        end
        Counted.new(rows: Tally.ranked(rows.select { |_, count| count.positive? }), large: 0, unchecked:)
      end

      # Without asking about the name: of the whole collection, every document of the person counts. Otherwise
      # HTM's counts of the spellings add up to the person's, when it listed every spelling that has documents
      # and no document has two of them.
      #
      # @return [Integer, nil] what is known for certain; nil: it has to be asked
      def said(name, counts)
        return @authors.person_ids(name).to_a.size if @set.query.empty?

        person = @authors.person(name)
        return if person&.doubled

        spellings = person&.spellings || [ name ]
        counts.values_at(*spellings).compact.sum if counts.size < ResultSet::KEPT || spellings.all? { counts.key?(it) }
      end

      def total_with(key, value)
        filter = Query::Filter.new(kind: :facet, key:, value:)
        filter.readable? ? @set.narrowed { it.with(filter) }.facets(by: {})[:total] : 0
      end
    end
  end
end
