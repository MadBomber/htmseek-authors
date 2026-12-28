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
        rows = HTM.db[:htmseek_documents].where(collection_id: collection.id, forgotten_at: nil, id: remembered(collection.namespace))
                  .select_map([ :id, Sequel.lit("details->'people'").as(:people) ])
        rows.filter_map { |id, people| paper(id, people.to_a) }
      end

      # @return [Sequel::Dataset] the documents that a memory of their current text names: those that HTM
      #   counts. One that waits for its first import, or whose text another has, is found by no search
      def remembered(namespace)
        current = HTM.db[:htmseek_pieces].join(:htmseek_versions, { id: :version_id, current: true })
        current.join(:nodes, { id: Sequel[:htmseek_pieces][:node_id], deleted_at: nil, namespace: })
               .where(Sequel.lit("(nodes.metadata ->> 'document_id')::bigint = htmseek_versions.document_id"))
               .select(Sequel[:htmseek_versions][:document_id])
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
