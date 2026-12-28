# frozen_string_literal: true

module Htmseek
  class Authors
    # An author as the page shows one, and articles with what they are about
    class Portrait
      # @param data [Dataset]
      def initialize(data)
        @data      = data
        @interests = Interests.new(data)
      end

      # @param person [Person]
      # @return [Hash] place: where the author worked at the time of the newest article that says so
      def brief(person) = { **person.brief, place: places(person).first }

      # @param person [Person]
      # @return [Hash]
      def author(person) = { kind: "author", **person.names, places: places(person), **about(person.article_ids) }

      # @param ids [Array<Integer>]
      # @return [Hash] articles: the newest first, interests: see Interests#of
      def about(ids)
        articles = newest_first(ids).map { @data.article(it) }
        { articles: articles.map { { id: it.id, name: it.title, year: it.year, venue: it.venue } }, interests: @interests.of(ids) }
      end

      private

      # @return [Array<String>] where the person worked, the newest first
      def places(person) = person.affiliations { newest_first(it) }

      def newest_first(ids) = ids.sort_by { [ @data.article(it).date.to_s, it ] }.reverse
    end
  end
end
