# The authors and institutions of what is searched, with a find box of its own
class Htmseek::Authors::PeopleController < Htmseek::PluginController
  include Narrowed

  LONGEST = 200

  allow_unauthenticated_access

  # Beside the query: find=crnic, only those of that name; more=authors or institutions, the long list
  def index
    find, more = sought(params[:find]), params[:more].to_s
    unless_known(find, more) do
      json(**about_set, **panel(find, more).to_h)
      no_store if result_set.trouble
    end
  end

  private
    def panel(find, more)
      Htmseek::Authors::Panel.new(result_set, Htmseek::Authors.of(collection), find:, more:, limit: Htmseek::Settings.section("core")["column_values"])
    end

    # @return [String, nil]
    # @raise [Refusal]
    def sought(text)
      return unless text.is_a?(String) && text.present?

      refuse 400, "That is too long for a name. Shorten it to #{LONGEST} characters." if text.size > LONGEST
      text.strip
    end
end
