# frozen_string_literal: true

module Htmseek
  class Authors
    # What some words found. words: those looked for, corrected when nothing had the typed ones;
    # people: Array<Person>; places: the affiliations
    Found = Data.define(:words, :corrected, :people, :places) do
      def initialize(people: [], places: [], **) = super

      def none? = people.empty? && places.empty?
      def size  = people.size + places.size
    end
  end
end
