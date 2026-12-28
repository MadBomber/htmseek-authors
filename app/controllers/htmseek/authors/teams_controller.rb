# Who keeps writing together, among the documents that match the query. Of each
# only the date, the title and the authors are read, by one statement, so of a
# larger result the first ResultSet::KEPT are looked at, and the answer says so.
# What is worked out is kept for the last few searches until the collection changes.
class Htmseek::Authors::TeamsController < Htmseek::PluginController
  include Narrowed

  allow_unauthenticated_access

  def index
    unless_known do
      json({ **about_set, **teams })
      response.cache_control.merge!(no_store: true) if result_set.trouble
    end
  end

  private
    def place = @place ||= Htmseek::ResultSet::Place.new(collection, Htmseek.registry)

    def result_set = @result_set ||= Htmseek::ResultSet.new(query, collection, place:)

    # Without the model that did not answer the documents are other ones: that is not kept
    def teams
      ids = result_set.ids
      work = -> { worked_out(ids) }
      return work.call if result_set.trouble

      kept = Htmseek::ResultSet::Asking.new(place).keep(:teams) { Htmseek::Dataset::Parts.new }
      kept.fetch([ place.digest, query.fingerprint ], &work)
    end

    # first - how many documents the teams are of; nil: of all that match
    def worked_out(ids)
      read = ids.first(Htmseek::ResultSet::KEPT)
      { first: (read.size unless result_set.complete?), **Htmseek::Authors::Teams.of(Htmseek::Authors::Teams.writings(collection.id, read)) }
    end
end
