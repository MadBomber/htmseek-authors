# frozen_string_literal: true

require "did_you_mean"
%w[found interests people portrait roster teams].each { require_relative "authors/#{it}" }

module Htmseek
  # Finds articles by who wrote them or where the authors work, and says what
  # those articles are about. It works on names alone, without HTM or a model.
  #
  # A source has no list of institutions, only what each author wrote, in many
  # spellings. So a search takes every affiliation that has all of the words.
  class Authors
    SMALL   = %w[a an and at for in of the].freeze
    LISTED  = 60 # authors at most in an answer
    GUESSES = 4  # corrections tried for one word

    # How many documents have each author; and the names go into HTM's metadata
    FACET = Facet.new(key: "authors", label: "Authors", type: :list, read: ->(document) { document.people.map(&:name) })

    VIEWS = [
      View.new(id: "authors.people", slot: :search_panel, title: "Author or institution", script: "/plugins/authors/people.js"),
      View.new(id: "authors.names", slot: :drawer, title: "Authors", script: "/plugins/authors/names.js", order: 10, replaces: "people"),
      View.new(id: "authors.teams", slot: :observatory, title: "Teams", script: "/plugins/authors/teams.js", order: 40)
    ].freeze

    class << self
      # @param data [Dataset]
      # @return [Authors] of a collection, made on first use and kept with what was read of it
      def for(data) = data.keep(:authors) { new(data) }

      # @param text [String]
      # @return [Array<String>] its words in small letters, without accents and marks
      def words(text) = text.unicode_normalize(:nfd).gsub(/\p{Mn}|(?<=\p{L})['’](?=\p{L})/, "").downcase.scan(/[[:alnum:]]+/)

      # "Joaquin M Espinosa" is also found by "Espinosa JM"
      def name_words(name)
        words = words(name)
        words + [ words[0...-1].map { it[0] }.join ]
      end

      # @return [Array<String>] the words worth looking for; all of them when they are all small
      def wanted(query)
        words = words(query)
        telling = words - SMALL
        telling.empty? ? words : telling
      end
    end

    # @param data [Dataset]
    def initialize(data)
      @data   = data
      @people = Roster.people(data.articles)
      @names  = @people.to_h { |person| [ person, person.spellings.map { Authors.name_words(it) } ] }
      @texts  = @people.flat_map { it.places.values.flatten }.uniq.to_h { [ it, Authors.words(it) ] }
    end

    # @param query [String]
    # @return [Found] whole words first, then beginnings of words, then words spelled alike
    def find(query)
      words = self.class.wanted(query)
      return Found.new(words:, corrected: false) if words.empty?

      exact = match(words)
      exact.none? ? corrected(words) || exact : exact
    end

    # What the page shows for a search
    #
    # @param query [String]
    # @param name [String, nil] one of the authors found; without it the page opens on the
    #   institution if there is one, else on the author with the most articles
    # @return [Hash]
    def answer(query, name: nil)
      found    = find(query)
      listed   = found.most_first
      portrait = Portrait.new(@data)
      {
        query:, words: found.name, corrected: found.corrected,
        institution: found.institution, authors: listed.first(LISTED).map { portrait.brief(it) }, authors_found: listed.size,
        shown: shown(found, name, portrait)
      }
    end

    # @return [Integer] articles by an author or from an institution of that name, spelled as typed
    def count(query)
      words = self.class.words(query) - SMALL
      words.empty? ? 0 : matching(words, :==).article_ids.size
    end

    # @param ids [Array<Integer>] articles
    # @return [Hash] see Interests#of
    def interests(ids) = Interests.new(@data).of(ids)

    private

    def shown(found, name, portrait)
      author = name ? @people.find { it.spellings.include?(name) } : found.opening_author
      author ? portrait.author(author) : found.portrait { portrait.about(it) }
    end

    def match(words)
      whole = matching(words, :==)
      whole.none? ? matching(words, :start_with?) : whole
    end

    # @param how [Symbol] :== or :start_with?
    def matching(words, how)
      texts  = @texts.select { |_, text| fits?(text, words, how) }.keys.to_set
      people = @people.select { |person| @names[person].any? { fits?(it, words, how) } }
      Found.new(words:, corrected: false, people:, places: @people.flat_map { it.places_among(texts) })
    end

    # @param text [Array<String>] the words of a name or an affiliation
    def fits?(text, words, how) = words.all? { |word| text.any? { it.public_send(how, word) } }

    # @return [Found, nil] by the guess that finds the most articles
    def corrected(words)
      guesses(words).map { match(it) }.reject(&:none?).max_by { it.article_ids.size }&.with(corrected: true)
    end

    # @return [Array<Array<String>>] the words with unknown ones replaced by known ones
    def guesses(words)
      known        = (@names.values.flatten + @texts.values.flatten).uniq
      checker      = DidYouMean::SpellChecker.new(dictionary: known)
      first, *rest = words.first(8).map { known.include?(it) ? [ it ] : checker.correct(it).first(GUESSES).presence || [ it ] }
      first.product(*rest).first(200) - [ words ]
    end
  end
end
