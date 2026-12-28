# frozen_string_literal: true

require "did_you_mean"
%w[found people roster index affiliations teams tally panel kept].each { require_relative "authors/#{it}" }

module Htmseek
  # Who wrote the documents and where they work, so that a search can be narrowed
  # by either. It works on names alone, without HTM or a model.
  #
  # One person may be written in several ways, which People puts together. A source
  # has no list of institutions, only what each author wrote, so an institution is
  # every affiliation that has all of the words.
  class Authors
    SMALL   = %w[a an and at for in of the].freeze
    # Correcting takes time for every word and every way to put the guesses together, and a visitor may ask for it
    GUESSES   = 4  # corrections tried for one word
    CORRECTED = 3  # misspelled words at most; with more nothing is corrected
    TRIED     = 10 # ways to put the guesses together

    # A document that says who wrote it. people: Array<Htmseek::Person>
    Paper = Data.define(:id, :people) do
      def authors = people.map(&:name)
    end

    # How many documents have each author, and the names go into HTM's metadata. A
    # filter finds a person however the name is written
    FACET = Facet.new(key: "authors", label: "Authors", type: :list, read: ->(document) { document.people.map(&:name) },
                      ids: ->(collection, name, limit) { Authors.of(collection).person_ids(name)&.first(limit) })

    # Nothing is stored for it: the affiliations that have all of the words are looked for
    INSTITUTION = Facet.new(key: "institution", label: "Institution", type: :list,
                            ids: ->(collection, words, limit) { Authors.of(collection).institution_ids(words)&.first(limit) })

    VIEWS = [
      View.new(id: "authors.people", slot: :search_panel, title: "People", script: "/plugins/authors/people.js"),
      View.new(id: "authors.names", slot: :drawer, title: "Authors", script: "/plugins/authors/names.js", order: 10, replaces: "people"),
      View.new(id: "authors.teams", slot: :observatory, title: "Teams", script: "/plugins/authors/teams.js", order: 40)
    ].freeze

    class << self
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

    # @return [Array<Person>]
    attr_reader :people

    # @return [Affiliations]
    attr_reader :affiliations

    # @param papers [Array<#id, #people, #authors>]
    def initialize(papers)
      @people       = Roster.people(papers)
      @spelled      = @people.flat_map { it.spellings.product([ it ]) }.to_h
      @names        = Index.new(@spelled.keys.to_h { [ it, Authors.name_words(it) ] })
      @affiliations = Affiliations.new(@people)
    end

    # @param name [String] any spelling
    # @return [Person, nil]
    def person(name) = @spelled[name]

    # @return [Array<Integer>, nil] the documents of the person; nil when nobody is called that
    def person_ids(name) = person(name)&.article_ids&.sort

    # @param text [String] words of an affiliation, or one in full
    # @return [Array<Integer>, nil] the documents with an affiliation that has all of them; nil when none has
    def institution_ids(text)
      words = self.class.wanted(text)
      return if words.empty?

      ids = affiliations.documents(words)
      ids unless ids.empty?
    end

    # @param query [String]
    # @return [Found] whole words first, then beginnings of words, then words spelled alike
    def find(query)
      words = self.class.wanted(query)
      return Found.new(words:, corrected: false) if words.empty?

      exact = match(words)
      exact.none? ? corrected(words) || exact : exact
    end

    # @param words [Array<String>] of which some are not known
    # @return [Array<Array<String>>] the words with those replaced by known ones, the likeliest first
    def guesses(words)
      unknown = words.uniq.reject { known?(it) }
      return [] if unknown.empty? || unknown.size > CORRECTED

      first, *rest = words.map { known?(it) ? [ [ it, 0 ] ] : spelled(it).each_with_index.to_a }
      ways = first.product(*rest).sort_by { |way| way.sum(&:last) }.first(TRIED)
      ways.map { |way| way.map(&:first) } - [ words ]
    end

    private

    def match(words)
      whole = matching(words, :==)
      whole.none? ? matching(words, :start_with?) : whole
    end

    # @param how [Symbol] :== or :start_with?
    def matching(words, how)
      people = @names.fitting(words, how).map { @spelled[it] }.uniq
      Found.new(words:, corrected: false, people:, places: affiliations.that_fit(words, how))
    end

    # @return [Found, nil] by the guess that finds the most
    def corrected(words)
      guesses(words).map { match(it) }.reject(&:none?).max_by(&:size)&.with(corrected: true)
    end

    def known?(word) = @names.word?(word) || affiliations.word?(word)

    # @return [Array<String>] the known words that may be meant; the word itself when there is none
    def spelled(word)
      @by_length ||= (@names.words | affiliations.words).group_by(&:size)
      near = @by_length.values_at(*(word.size - 2..word.size + 2)).compact.flatten
      DidYouMean::SpellChecker.new(dictionary: near).correct(word).first(GUESSES).presence || [ word ]
    end
  end
end
