# frozen_string_literal: true

require "did_you_mean"
%w[found people roster teams panel kept].each { require_relative "authors/#{it}" }

module Htmseek
  # Who wrote the documents and where they work, so that a search can be narrowed
  # by either. It works on names alone, without HTM or a model.
  #
  # One person may be written in several ways, which People puts together. A source
  # has no list of institutions, only what each author wrote, so an institution is
  # every affiliation that has all of the words.
  class Authors
    SMALL   = %w[a an and at for in of the].freeze
    GUESSES = 4 # corrections tried for one word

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

    # @param papers [Array<#id, #people, #authors>]
    def initialize(papers)
      @people  = Roster.people(papers)
      @spelled = @people.flat_map { |person| person.spellings.map { [ it, person ] } }.to_h
      @names   = @people.to_h { |person| [ person, person.spellings.map { Authors.name_words(it) } ] }
      @places  = @people.flat_map { it.places.flat_map { |id, texts| texts.map { |text| [ text, id ] } } }
                        .group_by(&:first).transform_values { |pairs| pairs.map(&:last).uniq }
      @texts   = @places.keys.to_h { [ it, Authors.words(it) ] }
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

      ids = affiliated(words).flat_map { @places[it] }.uniq.sort
      ids unless ids.empty?
    end

    # @return [Hash{String => Array<Integer>}] each affiliation and the documents it is given in
    def affiliations = @places

    # @param query [String]
    # @return [Found] whole words first, then beginnings of words, then words spelled alike
    def find(query)
      words = self.class.wanted(query)
      return Found.new(words:, corrected: false) if words.empty?

      exact = match(words)
      exact.none? ? corrected(words) || exact : exact
    end

    private

    def match(words)
      whole = matching(words, :==)
      whole.none? ? matching(words, :start_with?) : whole
    end

    # @return [Array<String>] the affiliations with whole words, else with beginnings of them
    def affiliated(words)
      whole = texts_that_fit(words, :==)
      whole.empty? ? texts_that_fit(words, :start_with?) : whole
    end

    def texts_that_fit(words, how) = @texts.select { |_, text| fits?(text, words, how) }.keys

    # @param how [Symbol] :== or :start_with?
    def matching(words, how)
      people = @people.select { |person| @names[person].any? { fits?(it, words, how) } }
      Found.new(words:, corrected: false, people:, places: texts_that_fit(words, how))
    end

    # @param text [Array<String>] the words of a name or an affiliation
    def fits?(text, words, how) = words.all? { |word| text.any? { it.public_send(how, word) } }

    # @return [Found, nil] by the guess that finds the most
    def corrected(words)
      guesses(words).map { match(it) }.reject(&:none?).max_by(&:size)&.with(corrected: true)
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
