# frozen_string_literal: true

module Htmseek
  class Authors
    # spellings: every form of the name. places: article id => affiliations given there
    Person = Data.define(:name, :spellings, :article_ids, :places) do
      def brief = { name:, articles: article_ids.size }
      def names = { name:, spellings: spellings - [ name ] }

      # @yieldparam ids [Array<Integer>] articles that say where the person works
      # @yieldreturn [Array<Integer>] the same in the order wanted
      # @return [Array<String>] the affiliations in that order
      def affiliations = yield(places.keys).flat_map { places[it] }.uniq

      # @param texts [Set<String>] affiliations
      # @return [Array<Array(Person, Integer, String)>] this person, an article and an affiliation given there
      def places_among(texts) = places.flat_map { |id, given| [ self ].product([ id ], given.select { texts.include?(it) }) }
    end

    # Who wrote the articles
    module Roster
      # One name under one article, as it is written there
      Byline = Data.define(:article_id, :name, :places)

      module_function

      # @param articles [Array<Dataset::Article>]
      # @return [Array<Person>]
      def people(articles)
        person = People.persons(articles.map(&:authors))
        articles.flat_map { bylines(it) }.group_by { person[it.name] }.map { |name, lines| person(name, lines) }
      end

      # @return [Array<Byline>]
      def bylines(article)
        article.people.group_by(&:name).map { |name, same| Byline.new(article_id: article.id, name:, places: same.flat_map(&:places).uniq) }
      end

      # @param lines [Array<Byline>] of one person
      def person(name, lines)
        Person.new(name:, spellings: lines.map(&:name).uniq, article_ids: lines.map(&:article_id).uniq, places: places(lines))
      end

      # @return [Hash{Integer => Array<String>}] only the articles that say where the person works
      def places(lines)
        lines.reject { it.places.empty? }.group_by(&:article_id).transform_values { it.flat_map(&:places).uniq }
      end
    end
  end
end
