# Who keeps writing together, among the articles that the filters of the charts leave
class Htmseek::Authors::TeamsController < Htmseek::PluginController
  include Observed

  allow_unauthenticated_access

  def index = json(Htmseek::Authors::Teams.of(observatory.articles))
end
