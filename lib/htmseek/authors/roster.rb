# frozen_string_literal: true

module Htmseek
  class Authors
    # spellings: every form of the name. places: article id => affiliations given there.
    # extras: article id => the spellings beyond one that the article names the person with. The counts of the
    # spellings add up to more than the person's documents by these
    Person = Data.define(:name, :spellings, :article_ids, :places, :extras)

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
        ids = lines.map(&:article_id)
        extras = ids.tally.filter_map { |id, times| [ id, times - 1 ] if times > 1 }.to_h
        Person.new(name:, spellings: lines.map(&:name).uniq, article_ids: ids.uniq, places: places(lines), extras:)
      end

      # @return [Hash{Integer => Array<String>}] only the articles that say where the person works
      def places(lines)
        lines.reject { it.places.empty? }.group_by(&:article_id).transform_values { it.flat_map(&:places).uniq }
      end
    end
  end
end
