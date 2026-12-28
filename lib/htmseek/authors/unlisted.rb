# frozen_string_literal: true

module Htmseek
  class Authors
    # The counts of a result set that is not listed in full: there are no documents to look through. HTM
    # counts the spellings it lists. What that does not say is found out by asking which of some documents
    # are in the set: those that name a person twice, or all of a person whose spellings HTM did not list.
    #
    # With search by meaning every question asks a model again, so none is: what HTM counted is then the
    # least there is. So is every number of a set that has more documents than HTM was asked about.
    class Unlisted
      QUERIES = 5 # questions about documents at most, each of as many as HTM lists ids

      # counts - Hash{String => Integer} of the spellings; capped - whether those are minimums
      Listing = Data.define(:counts, :capped) do
        # @return [Boolean] whether it has every spelling that has documents
        def whole? = !capped && counts.size < ResultSet::KEPT

        # @return [Boolean] whether it says of each of these how many documents it has
        def covers?(spellings) = whole? || spellings.all? { counts.key?(it) }

        # @param answer [Hash] of HTM#facets by the spellings
        def self.from(answer)
          new(counts: answer[:metadata].fetch("authors").transform_keys(&:to_s),
              capped: answer[:total_is] == :capped || answer[:capped].to_a.any?)
        end
      end

      # @param set [ResultSet]
      # @param authors [Authors] of the set's collection
      # @param queries [Integer] see QUERIES
      def initialize(set, authors, queries: QUERIES)
        @questions = Questions.new(set)
        @authors   = authors
        @queries   = queries
      end

      # @param among [Array<Person>, nil] only these; nil: those that HTM lists
      # @param most [Integer] no more than these have to be counted
      # @return [Tally::Counted]
      def people(among, most)
        listing = @questions.spellings
        people  = candidates(among, listing)
        return minimums(people, listing) if @questions.meaning?

        counted = exact(people, most)
        @questions.exact? ? counted : counted.with(least: people.map(&:name))
      end

      # @param waiting [Array<Candidate>] all, in their order
      # @param coming [Candidate, nil] the next one that can be chosen and was not asked about; nil: none is left
      # @return [Array<Candidate>] those up to the last one that can be chosen and was asked about; all of
      #   them when none is left
      def self.reached(waiting, coming)
        return waiting unless coming

        before = waiting.take_while { !it.equal?(coming) }
        before.first(before.rindex(&:held?).to_i)
      end

      private

      # @return [Array<Candidate>] those of the most listed documents first
      def candidates(among, listing)
        counts = listing.counts
        names  = among ? among.map(&:name) : counts.keys.map { name_of(it) }.uniq
        ranked(names, counts).map { candidate(it, listing) }
      end

      def name_of(spelling) = @authors.person(spelling)&.name || spelling

      def candidate(name, listing)
        person = @authors.person(name)
        Candidate.new(name:, ids: @authors.person_ids(name).to_a, spellings: person&.spellings || [ name ],
                      extras: person&.extras || {}, listing:, everything: @questions.everything?)
      end

      # @return [Array<String>] those of the most listed documents first, so that they are counted
      def ranked(names, counts)
        sums = counts.each_with_object(Hash.new(0)) { |(spelling, count), all| all[name_of(spelling)] += count }
        names.sort_by { [ -sums.fetch(it, 0), -@authors.person_ids(it).to_a.size, it ] }
      end

      # Those who can be chosen are taken in their order until as many as most may have documents; they are
      # asked about at once. Who turns out to have none makes room for the next. What is then left to ask is
      # for those who cannot be chosen and are among the ones reached. Whoever was passed over is said, also
      # when the list is full: that one may have more documents than those in it
      def exact(waiting, most)
        offered = waiting.select(&:held?)
        rows, skipped, left = [], false, @queries
        while (wanted = most - rows.size).positive? && offered.any?
          found, left, over = asked(offered, wanted, left)
          skipped ||= over
          rows.concat(found)
        end
        refused = Unlisted.reached(waiting, offered.first).reject(&:held?)
        found, _, over = asked(refused, refused.size, left)
        counted(rows + found, unchecked: skipped || over)
      end

      # @param left [Integer] questions that may still be asked
      # @return [Array(Array<Array(Candidate, Integer)>, Integer, Boolean)] who has documents, with the number;
      #   the questions that are left; and whether somebody was passed over for want of room
      def asked(waiting, wanted, left)
        people, documents, over = batch(waiting, wanted, left * ResultSet::KEPT)
        matched = @questions.among(documents)
        [ with_documents(people) { it.count(matched) }, left - documents.size.ceildiv(ResultSet::KEPT), over ]
      end

      # @return [Array<Array(Candidate, Integer)>] those that the block counts a document for
      def with_documents(people) = people.map { [ it, yield(it) ] }.select { |_, count| count.positive? }

      # @param waiting [Array<Candidate>] people that are taken from it
      # @param room [Integer] documents that may still be asked about
      # @return [Array(Array<Candidate>, Array<Integer>, Boolean)] the people, the documents to ask about, and
      #   whether somebody was left out for want of room
      def batch(waiting, wanted, room)
        people, documents, over = [], Set.new, false
        while wanted.positive? && (person = waiting.shift)
          more = documents | person.needed
          next over = true if more.size > room

          people << person
          documents = more
          wanted -= 1 if person.held? && person.known != 0
        end
        [ people, documents.to_a, over ]
      end

      # What HTM's counts say at least, with nothing asked
      def minimums(people, listing)
        rows   = with_documents(people, &:least)
        unsure = listing.capped ? people : people.reject(&:certain?)
        counted(rows, unchecked: !listing.whole? && people.size > rows.size, least: unsure.map(&:name))
      end

      def counted(rows, unchecked:, least: [])
        held, left_out = rows.partition { |person, _| person.held? }.map { named(it) }
        Tally::Counted.new(rows: held, left_out:, unchecked:, least:)
      end

      def named(rows) = Tally.ranked(rows.map { |person, count| [ person.name, count ] })
    end
  end
end
