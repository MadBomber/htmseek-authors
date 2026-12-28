# frozen_string_literal: true

module Htmseek
  class Authors
    # The chart of who keeps writing together
    module Teams
      LEAST = 3 # articles that make a team worth a row
      # Authors of one document that are paired. Every one is paired with every other, so one
      # document with thousands of them would hold up everybody.
      MOST_AUTHORS = 50

      # All that a team is worked out from
      Writing = Data.define(:id, :date, :title, :authors)

      module_function

      # @param collection_id [Integer]
      # @param ids [Array<Integer>] documents of it
      # @return [Array<Writing>] read by one statement, without their texts
      def writings(collection_id, ids)
        names = Sequel.function(:jsonb_path_query_array, :details, "$.people[*].name").as(:authors)
        rows  = ::Document.live.where(collection_id:, id: ids).order(:id).select(:id, :date, :title, names).naked.all
        rows.map { Writing.new(**it, authors: it[:authors].to_a) }
      end

      # @param articles [Array<#id, #date, #title, #authors>]
      # @return [Hash] rows: the teams with several articles, see People.teams; alone: articles that
      #   share no author with another; dated: all that have a date; authors: distinct people; and
      #   where documents have more than +most+ authors, cut: how many, and most:
      def of(articles, most: MOST_AUTHORS)
        dated, said = paired(articles.select(&:date), most)
        teams, authors = People.teams(dated).values_at(:teams, :authors)
        sizes = teams.map { it[:articles].size }
        { rows: teams.zip(sizes).filter_map { |team, size| team if size >= LEAST }, alone: sizes.count(1), dated: dated.size, authors:, **said }
      end

      # @return [Array(Array, Hash)] the articles with at most +most+ authors each, and what was cut: cut: and most:
      def paired(articles, most)
        cut = articles.count { it.authors.size > most }
        return [ articles, {} ] if cut.zero?

        [ articles.map { first_authors(it, most) }, { cut:, most: } ]
      end

      def first_authors(article, most) = Writing.new(id: article.id, date: article.date, title: article.title, authors: article.authors.first(most))
    end
  end
end
