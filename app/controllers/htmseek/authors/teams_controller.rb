# Who keeps writing together, among the documents that match the query. Of each
# only the date, the title and the authors are read, by one statement, so of a
# larger result the first Htmseek::Search.limit are looked at, and the answer says so.
# What is worked out is kept for the last few searches until the collection changes.
class Htmseek::Authors::TeamsController < Htmseek::PluginController
  allow_unauthenticated_access

  def index = answer { search.keep(:teams) { worked_out(search.ids) } }

  private
    # first - how many documents the teams are of; nil: of all that match
    def worked_out(ids)
      read = ids.first(Htmseek::Search.limit)
      { first: (read.size unless search.complete?), **Htmseek::Authors::Teams.of(Htmseek::Authors::Teams.writings(search.documents.cards(read))) }
    end
end
