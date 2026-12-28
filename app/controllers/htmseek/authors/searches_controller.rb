# Articles by who wrote them, or where the authors work
class Htmseek::Authors::SearchesController < Htmseek::PluginController
  LONGEST = 200

  allow_unauthenticated_access

  # ?q=crnic, and &name=... to choose one of the authors found
  def index
    name = params[:name]
    json(authors.answer(query, name: (name if name.is_a?(String) && name.present?)))
  end

  # How many articles are by somebody, or from an institution, of the name
  def count = json(articles: authors.count(query))

  private
    # @return [Htmseek::Authors]
    def authors = Htmseek::Authors.for(data)

    # @return [String]
    def query = checked(params[:q])

    # @raise [Refusal]
    def checked(query)
      refuse 400, "Type a name or an institution." unless query.is_a?(String) && query.present?
      refuse 400, "That is too long for a name. Shorten it to #{LONGEST} characters." if query.size > LONGEST
      query.strip
    end
end
