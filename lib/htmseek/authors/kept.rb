# frozen_string_literal: true

module Htmseek
  # Who wrote what in a collection, read once for each revision of it
  class Authors
    class << self
      # @param collection [Object] as the core hands it over
      # @return [Authors]
      def of(collection)
        library = Library.of(collection, plugin: "authors")
        library.keep(:authors) { new(papers(library)) }
      end

      # @param library [Library]
      # @return [Array<Paper>] of the documents that can be found, not forgotten, and say who wrote them
      def papers(library) = library.people.map { |id, people| Paper.new(id:, people:) }
    end
  end
end
