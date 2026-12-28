# frozen_string_literal: true

module Htmseek
  # Who wrote what in a collection, read once for each revision of it
  class Authors
    class << self
      # @param collection [#id, #revision]
      # @return [Authors]
      def of(collection) = kept[collection].at(collection.revision).keep(:authors) { new(papers(collection)) }

      # Made on first use: the core's classes are not there when the plugin is loaded
      def kept = @kept ||= PerCollection.new { ResultSet::Asking::Kept.new }

      # @return [Array<Paper>] of the documents that can be found, not forgotten, and say who wrote them
      def papers(collection)
        rows = HTM.db[:htmseek_documents].where(collection_id: collection.id, forgotten_at: nil, id: remembered)
                  .select_map([ :id, Sequel.lit("details->'people'").as(:people) ])
        rows.filter_map { |id, people| paper(id, people.to_a) }
      end

      # @return [Sequel::Dataset] the documents with a text in the memory. One that waits for its first
      #   import is found by no search, so nobody is known by it
      def remembered
        db = HTM.db
        db[:htmseek_versions].where(id: db[:htmseek_pieces].select(:version_id)).select(:document_id)
      end

      # @param people [Array<Hash>] as a document keeps them
      # @return [Paper, nil] nil when it names nobody
      def paper(id, people)
        return if people.empty?

        Paper.new(id:, people: people.map { Htmseek::Person.new(name: it["name"], places: it["places"].to_a) })
      end
    end
  end
end
