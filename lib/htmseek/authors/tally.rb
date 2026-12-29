# frozen_string_literal: true

module Htmseek
  class Authors
    # How many documents of a result set have each person and each affiliation: the total after choosing it.
    #
    # Of a set that is listed in full both are counted over its documents. Another one is counted by Unlisted.
    #
    # A filter of an institution holds as many documents as HTM lists ids. What more documents are of is not to
    # be chosen. A person is found by the spellings, whatever the number, so nobody is left out any more.
    class Tally
      # rows - Array of [ name, documents ], the most first; left_out - the same of those who have more documents
      # than a filter holds; unchecked - whether some were not counted; least - names whose count is a minimum
      Counted = Data.define(:rows, :left_out, :unchecked, :least) do
        def initialize(left_out: [], least: [], **) = super
      end

      # @param set [ResultSet]
      # @param authors [Authors] of the set's collection
      # @param queries [Integer] see Unlisted::QUERIES
      def initialize(set, authors, queries: Unlisted::QUERIES)
        @authors   = authors
        @unlisted  = Unlisted.new(set, authors, queries:)
        @questions = Questions.new(set)
        @ids       = (set.ids.to_set if set.complete?)
      end

      # @return [Boolean] whether the documents of the set are all listed
      def listed? = !@ids.nil?

      # @param among [Array<Person>, nil] only these; nil: anybody
      # @param most [Integer] no more than these have to be counted when the set is not listed
      # @return [Counted]
      def people(among, most) = listed? ? counted_here(among || @authors.people) : @unlisted.people(among, most)

      # @return [Boolean] whether what was typed cannot be counted, as that would ask a model again
      def unasked? = !listed? && @questions.meaning?

      # @return [String] the one name of who is written like that
      def name_of(spelling) = @authors.person(spelling)&.name || spelling

      # @return [Integer, nil] documents of the set with an affiliation that has these words; nil: too many in
      #   the collection for a filter
      def institution(text)
        documents = @authors.institution_ids(text).to_a
        return unless Tally.holds?(documents)

        listed? ? within(documents).size : @questions.total_with("institution", text)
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

      # @return [Boolean] whether a filter can hold these
      def self.holds?(documents) = documents.size <= ResultSet::KEPT

      # @param rows [Array<Array(String, Integer)>]
      # @return [Array<Array(String, Integer)>] the most first
      def self.ranked(rows) = rows.sort_by { |name, count| [ -count, name ] }

      private

      def within(documents) = documents.select { @ids.include?(it) }

      # @return [Array<Array(String, Array<Integer>)>] the affiliations of the set's documents
      def given(among)
        all = @authors.affiliations.to_h
        all = all.slice(*among) if among
        all.transform_values { within(it) }.reject { |_, documents| documents.empty? }.to_a
      end

      def counted_here(among)
        rows = among.map { [ it.name, within(it.article_ids).size ] }.select { |_, count| count.positive? }
        Counted.new(rows: Tally.ranked(rows), unchecked: false)
      end
    end
  end
end
