# frozen_string_literal: true

module Htmseek
  class Authors
    # What a result set that is not listed in full is asked, for Unlisted and Tally
    class Questions
      # @param set [ResultSet]
      def initialize(set)
        @set = set
      end

      # @return [Boolean] whether a question about the set would ask a model again
      def meaning? = @set.query.then { it.meaning && it.words? }

      # @return [Boolean] false: it has more documents than HTM was asked about, so a count over it is a minimum
      def exact? = @set.exact?

      # @return [Boolean] whether nothing narrows it: it is the whole collection
      def everything? = @set.query.empty?

      # @return [Unlisted::Listing] the spellings that HTM lists
      def spellings = Unlisted::Listing.from(@set.facets(by: { metadata: { "authors" => { limit: ResultSet::KEPT } } }))

      # @return [Integer] documents of the set after choosing the value; 0 when no address can say it
      def total_with(key, value)
        filter = Query::Filter.new(kind: :facet, key:, value:)
        filter.readable? ? @set.narrowed { it.with(filter) }.facets(by: {})[:total] : 0
      end

      # One question for as many as HTM lists ids
      #
      # @return [Set<Integer>] those of the documents that are in the set
      def among(documents)
        documents.each_slice(ResultSet::KEPT).flat_map { listed(it) }.to_set
      end

      private

      def listed(documents)
        only   = Query::Filter.new(kind: :only, key: "", value: documents.join("-"))
        answer = @set.narrowed { it.with(only) }.facets(by: { metadata: { Matching::DOCUMENT => { limit: ResultSet::KEPT } } })
        answer[:metadata].fetch(Matching::DOCUMENT).keys.map { Integer(it.to_s, 10) }
      end
    end
  end
end
