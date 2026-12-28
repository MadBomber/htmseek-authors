# frozen_string_literal: true

module Htmseek
  class Authors
    # What articles are about: what they name often and others seldom
    class Interests
      # Something the articles have. articles: how many of them; extra: what else
      # speaks for it; total: all articles there are
      Interest = Data.define(:thing, :articles, :extra, :total) do
        def entity = { id: thing.id, name: thing.name, type: thing.type, articles: }
        def tag    = { id: thing.id, name: thing.label, articles: }

        # @return [Float] how telling the thing is: 0 for what every article has
        def weight = (articles + (0.2 * Math.log(1 + extra))) * Math.log(total.fdiv(thing.article_ids.size))
        def rank   = [ -weight, thing.id ]
      end

      # @param data [Dataset]
      def initialize(data) = @data = data

      # @param ids [Array<Integer>] articles
      # @return [Hash] topics:, entities:, tags: each with the number of these articles
      def of(ids, limit: 12)
        articles = ids.map { @data.article(it) }
        entities = articles.flat_map(&:entity_ids).map { @data.entity(it) }
        tags     = articles.flat_map(&:tag_ids).map { @data.tag(it) }.select(&:vocabulary)
        {
          topics: topics(articles),
          entities: telling(entities, sentences(articles)).first(limit).map(&:entity),
          tags: telling(tags, {}).first(limit).map(&:tag)
        }
      end

      # @return [Array<Hash>] those of the most articles first
      def topics(articles)
        found = articles.map(&:topic).tally.filter_map { |id, count| @data.topic(id)&.then { { id:, name: it.name, articles: count } } }
        found.sort_by { -it[:articles] }
      end

      # @return [Hash{Integer => Integer}] entity => sentences of the articles that name it
      def sentences(articles) = articles.flat_map(&:proposition_ids).flat_map { @data.proposition(it).entity_ids }.tally

      # @param things [Array<#id, #article_ids>] once for each article that has it
      # @param extra [Hash{Integer => Integer}] what else speaks for a thing
      # @return [Array<Interest>] the most telling first, without what every article has
      def telling(things, extra)
        total = @data.articles.size
        found = things.group_by(&:id).map { |id, same| Interest.new(thing: same.first, articles: same.size, extra: extra.fetch(id, 0), total:) }
        found.select { it.weight.positive? }.sort_by(&:rank)
      end
    end
  end
end
