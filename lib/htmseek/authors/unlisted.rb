# frozen_string_literal: true

module Htmseek
  class Authors
    # The counts of a result set that is not listed in full: there are no documents to look through. HTM
    # counts the spellings it lists, and what that does not say is asked for name by name.
    class Unlisted
      # @param set [ResultSet]
      # @param authors [Authors] of the set's collection
      # @param one_by_one [Integer] names at most that are asked for
      def initialize(set, authors, one_by_one:)
        @set        = set
        @authors    = authors
        @one_by_one = one_by_one
      end

      # @param among [Array<Person>, nil] only these; nil: those that HTM lists
      # @param most [Integer] no more than these have to be counted
      # @return [Tally::Counted]
      def people(among, most)
        counts = spelling_counts
        names  = among ? among.map(&:name) : counts.keys.map { name_of(it) }.uniq
        held, large = names.partition { holds?(it) }
        asked(ranked(held, counts), counts, most).with(large: large.size)
      end

      # @return [Integer] documents of the set after choosing the value; 0 when no address can say it
      def total_with(key, value)
        filter = Query::Filter.new(kind: :facet, key:, value:)
        filter.readable? ? @set.narrowed { it.with(filter) }.facets(by: {})[:total] : 0
      end

      private

      def holds?(name) = Tally.holds?(@authors.person_ids(name).to_a)

      # @return [Array<String>] those of the most listed documents first, so that they are counted
      def ranked(names, counts)
        sums = counts.each_with_object(Hash.new(0)) { |(spelling, count), all| all[name_of(spelling)] += count }
        names.sort_by { [ -sums.fetch(it, 0), -@authors.person_ids(it).to_a.size, it ] }
      end

      def name_of(spelling) = @authors.person(spelling)&.name || spelling

      # @return [Hash{String => Integer}] documents of the spellings that HTM lists
      def spelling_counts
        counts = @set.facets(by: { metadata: { "authors" => { limit: ResultSet::KEPT } } })[:metadata].fetch("authors")
        counts.transform_keys(&:to_s)
      end

      # A name without a document in the set is no row: it does not count toward most
      #
      # @return [Tally::Counted] of the first of these names that have documents, as many as most
      def asked(names, counts, most)
        left, rows, unchecked = @one_by_one, [], false
        names.each do |name|
          break if rows.size >= most

          count = said(name, counts)
          next unchecked = true if !count && left.zero?

          left -= 1 unless count
          count ||= total_with("authors", name)
          rows << [ name, count ] if count.positive?
        end
        Tally::Counted.new(rows: Tally.ranked(rows), large: 0, unchecked:)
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
    end
  end
end
