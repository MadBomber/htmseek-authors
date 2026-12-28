# frozen_string_literal: true

module Htmseek
  class Authors
    # Who wrote the articles together. Sources give one person several names
    # ("L T Ptomey", "Lauren T Ptomey"). Two names are taken for one person when
    # they can be the same name and share a co-author.
    module People
      NAMED = 3 # authors that name a team
      # Full names that one name is compared with. Every name of a surname against every other takes
      # seconds for the authors of a thousand papers, so where more than these share a surname and a
      # first initial, a name stays as it is written
      MOST_ALIKE = 50

      # The full names of one surname, by the initial they begin with and by their last given name. Two
      # names that can be one share the first of these, or, when one leaves out a name in front, the second
      class Full
        def initialize
          @initial = {}
          @last    = {}
        end

        # @param key [Array(String, String)] see People.first_and_last
        def add(name, key)
          [ @initial, @last ].zip(key) { |index, part| (index[part] ||= []) << name if part }
        end

        # @return [Array<String>] those that may be what a name of this key is short for
        def near(key)
          first, last = [ @initial, @last ].zip(key).map { |index, part| index.fetch(part, []) }
          return [] if first.size > MOST_ALIKE

          last.size > MOST_ALIKE ? first : first | last
        end
      end

      module_function

      # @param articles [Array<#id, #date, #title, #authors>]
      # @return [Hash] authors: how many people; teams: the articles linked by a
      #   person in common, largest first: { name:, authors:, articles: [{ id:, date:, title: }] }
      def teams(articles)
        person = persons(articles.map(&:authors))
        own    = articles.to_h { [ it, person.values_at(*it.authors).uniq ] }
        teams  = joined(articles, by_person(own).values).map { team(it, own) }
        { authors: person.values.uniq.size, teams: teams.sort_by { [ -it[:articles].size, it[:name] ] } }
      end

      # @param own [Hash{Object => Array<String>}] people of each article
      # @return [Hash{String => Array}] articles of each person
      def by_person(own)
        pairs = own.flat_map { |article, people| people.product([ article ]) }
        pairs.group_by(&:first).transform_values { it.map(&:last) }
      end

      def team(group, own)
        tally = group.flat_map { own[it] }.tally.sort_by { |name, count| [ -count, name ] }
        core  = tally.first(NAMED).map { |name, _count| family(name) }
        { name: core.join(", "), authors: tally.size, people: tally.first(6).map { |name, count| { name:, count: } },
          articles: group.sort_by(&:date).map { { id: it.id, date: it.date.iso8601, title: it.title } } }
      end

      # @param lists [Array<Array<String>>] the authors of each article
      # @return [Hash{String => String}] the longest form of each name
      def persons(lists)
        beside = beside(lists).transform_values(&:to_set)
        beside.keys.group_by { surname(it) }.values.map { |names| one_person_each(names, beside) }.reduce({}, :merge)
      end

      # @return [Hash{String => Array<String>}] keys of the co-authors of each name
      def beside(lists)
        pairs = lists.flat_map { each_beside(it) }
        pairs.each_with_object({}) { |(name, others), found| (found[name] ||= Set.new).merge(others) }.transform_values(&:to_a)
      end

      # @param names [Array<String>] the authors of one article
      # @return [Array<Array(String, Array<String>)>] each name, and the keys of the others
      def each_beside(names)
        keys = names.map { key(it) }
        names.zip(keys).map { |name, own| [ name, keys - [ own ] ] }
      end

      # @param names [Array<String>] with one surname
      # @param beside [Hash{String => Array<String>}] keys of the co-authors of each
      # @return [Hash{String => String}]
      def one_person_each(names, beside)
        full = Full.new
        names.sort_by { [ -it.size, it ] }.each_with_object({}) do |name, found|
          key   = first_and_last(name)
          alike = alike(name, full.near(key), beside)
          found[name] = alike.one? ? alike.first : name
          full.add(name, key) if found[name] == name
        end
      end

      # @return [Array(String, String)] the initial of the first given name, and the last given name; nils without one
      def first_and_last(name) = given(name).then { [ it.first&.[](0), it.last ] }

      # @return [Array<String>] the full names that +name+ may be short for
      def alike(name, full_names, beside)
        full_names.select { beside[it].intersect?(beside[name]) && same?(it, name) }
      end

      # @return [String] the surname with what belongs to it: "de Weger"
      def family(name)  = name[/(?:\b[[:lower:]]+ )*\S+\z/].to_s
      def surname(name) = bare(name).split.last.to_s.downcase
      def given(name)   = bare(name).delete(".").split[0...-1].map(&:downcase)

      # @return [String] without accents. Most names have none, and taking them apart costs
      def bare(name) = name.ascii_only? ? name : name.unicode_normalize(:nfd).gsub(/[\u0300-\u036f]/, "")

      # @return [String] surname and first initial: how a co-author is recognised
      def key(name) = "#{surname(name)} #{given(name).first.to_s[0]}"

      # @return [Boolean] whether both can be one name: each given name is the
      #   other, or its initial, or is left out, also in front ("F Nienke", "Nienke")
      def same?(one, other)
        short, long = [ given(one), given(other) ].sort_by(&:size)
        return false if short.empty?

        left_out_in_front?(short, long) || short.zip(long).all? { |name, full| same_given?(name, full) }
      end

      # @param short [Array<String>] fewer given names, or as many
      def left_out_in_front?(short, long)
        size = short.size
        size < long.size && short.first.size > 1 && long.last(size) == short
      end

      # @return [Boolean] whether two given names are one, or one is the initial of the other
      def same_given?(one, other) = one == other || (one[0] == other[0] && [ one, other ].any? { it.size == 1 })

      # @param links [Array<Array>] members that belong together
      # @return [Array<Array>] members of each group
      def joined(members, links)
        group = members.to_h { [ it, [ it ] ] }
        links.flat_map { it.each_cons(2).to_a }.each { |one, other| join(group, group[one], group[other]) }
        group.values.uniq(&:object_id)
      end

      # Makes two groups one
      #
      # @param group [Hash{Object => Array}] the group of each member
      def join(group, whole, added)
        return if whole.equal?(added)

        whole.concat(added)
        added.each { group[it] = whole }
      end
    end
  end
end
