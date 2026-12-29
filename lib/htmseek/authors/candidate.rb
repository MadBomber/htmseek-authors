# frozen_string_literal: true

module Htmseek
  class Authors
    # A person whose documents in a result set that is not listed have to be counted: what is known of it
    # from HTM's counts of the spellings, and which documents have to be asked about for the rest.
    #
    # ids - the person's documents; spellings - of the name; extras - see Person; listing - Unlisted::Listing;
    # everything - whether the set is the whole collection, where every document of the person counts
    Candidate = Data.define(:name, :ids, :spellings, :extras, :listing, :everything) do
      # @return [Boolean] whether the person can be chosen: always, since HTM is asked for the spellings
      def held? = true

      # @return [Boolean] whether HTM's counts of the spellings add up to the person's: it listed every spelling
      #   that has documents, and no document has two of them
      def certain? = extras.empty? && covered?

      # @return [Integer, nil] the count, when nothing has to be asked
      def known
        return ids.size if everything

        sum if certain?
      end

      # @return [Array<Integer>] the documents that have to be asked about for the count
      def needed
        return [] if known

        covered? ? extras.keys : ids
      end

      # @param matched [Set<Integer>] of the documents that were asked about, those of the set
      # @return [Integer]
      def count(matched)
        return known if known
        return ids.count { matched.include?(it) } unless covered?

        sum - extras.sum { |id, extra| matched.include?(id) ? extra : 0 }
      end

      # @return [Integer] documents of the set that have the person, or fewer
      def least
        counts = spelled
        [ counts.sum - extras.values.sum, counts.max.to_i ].max
      end

      private

      def covered? = listing.covers?(spellings)

      def spelled = listing.counts.values_at(*spellings).compact

      def sum = spelled.sum
    end
  end
end
