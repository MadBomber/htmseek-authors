# Who keeps writing together, among the documents that match the query. People are
# read from the documents, so of a larger result the first ResultSet::KEPT are
# looked at, and the answer says so.
class Htmseek::Authors::TeamsController < Htmseek::PluginController
  include Narrowed

  allow_unauthenticated_access

  def index = unless_known { json({ **about_set, first: first_of_many, **Htmseek::Authors::Teams.of(result_set.dataset.articles) }) }

  private
    # @return [Integer, nil] how many documents the teams are of; nil: of all that match
    def first_of_many = ([ result_set.ids.size, Htmseek::ResultSet::KEPT ].min unless result_set.complete?)
end
