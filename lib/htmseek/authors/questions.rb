# frozen_string_literal: true

module Htmseek
  class Authors
    # What a search that is not listed in full is asked, for Unlisted and Tally
    class Questions
      # @param search [Search]
      def initialize(search)
        @search = search
      end

      # @return [Boolean] whether a question about the search would ask a model again
      def meaning? = @search.by_meaning?

      # @return [Boolean] false: it has more documents than HTM was asked about, so a count over it is a minimum
      def exact? = @search.exact?

      # @return [Boolean] whether nothing narrows it: it is the whole collection
      def everything? = @search.everything?

      # @return [Unlisted::Listing] the spellings that HTM lists
      def spellings = Unlisted::Listing.from(@search.count("authors"))

      # @return [Integer] documents of the search after choosing the value; 0 when no address can say it
      def total_with(key, value) = @search.total_with(key, value)

      # One question for as many as HTM lists ids
      #
      # @return [Set<Integer>] those of the documents that match
      def among(documents) = @search.among(documents)
    end
  end
end
