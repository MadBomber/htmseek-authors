# frozen_string_literal: true

module Htmseek
  class Authors
    # The chart of who keeps writing together
    module Teams
      LEAST = 3 # articles that make a team worth a row

      module_function

      # @param articles [Array<Dataset::Article>]
      # @return [Hash] rows: the teams with several articles, see People.teams; alone: articles that
      #   share no author with another; dated: all that have a date; authors: distinct people
      def of(articles)
        dated = articles.select(&:date)
        teams, authors = People.teams(dated).values_at(:teams, :authors)
        sizes = teams.map { it[:articles].size }
        { rows: teams.zip(sizes).filter_map { |team, size| team if size >= LEAST }, alone: sizes.count(1), dated: dated.size, authors: }
      end
    end
  end
end
