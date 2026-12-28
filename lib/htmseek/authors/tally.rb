# frozen_string_literal: true

module Htmseek
  class Authors
    # How many documents of a result set have each person and each affiliation.
    #
    # Of a set that is listed in full both are counted over its documents. Of a
    # larger one the people are HTM's counts, and no affiliation can be counted:
    # there is no list of the documents to look through.
    class Tally
      # @param set [ResultSet]
      # @param authors [Authors] of the set's collection
      def initialize(set, authors)
        @set     = set
        @authors = authors
        @ids     = (set.ids.to_set if set.complete?)
      end

      # @return [Boolean] whether the documents of the set are all listed
      def listed? = !@ids.nil?

      # @return [Array<Array(String, Integer)>] each person and documents, the most first
      def people
        counts = listed? ? counted_here : counted_by_htm
        counts.select { |_, count| count.positive? }.sort_by { |name, count| [ -count, name ] }
      end

      # @return [String] the one name of who is written like that
      def name_of(spelling) = @authors.person(spelling)&.name || spelling

      # @return [Integer] documents of the set with an affiliation that has these words
      def institution(text) = within(@authors.institution_ids(text).to_a).size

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

      private

      def within(documents) = documents.select { @ids.include?(it) }

      # @return [Array<Array(String, Array<Integer>)>] the affiliations of the set's documents
      def given(among)
        all = @authors.affiliations.to_h
        all = all.slice(*among) if among
        all.transform_values { within(it) }.reject { |_, documents| documents.empty? }.to_a
      end

      def counted_here = @authors.people.to_h { [ it.name, within(it.article_ids).size ] }

      # HTM counts each spelling by itself
      def counted_by_htm
        counts = @set.facets(by: { metadata: { "authors" => { limit: ResultSet::KEPT } } })[:metadata].fetch("authors")
        counts.each_with_object(Hash.new(0)) { |(spelling, count), all| all[name_of(spelling.to_s)] += count }
      end
    end
  end
end
