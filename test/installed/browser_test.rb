# frozen_string_literal: true

require "htmseek/contracts/installed"
return unless Htmseek::Contracts::Installed.run?(__FILE__)

require "test_helper"
require "support/browser_test"

# People and Teams as a reader has them, with a real browser and the plugin as shipped. The core's own
# paths (test/browser) name nothing of a plugin, so they pass without this one.
class AuthorsBrowserTest < BrowserTest
  WORDS = "leukemia"
  FOUND = "/search/results?q=#{WORDS}"
  PANEL = ".people-panel"
  TEAMS = ".charts .of-plugins .figure"
  MOST  = 2 # of each list that are tried: a visitor may not search by meaning much more often

  def people(section) = choices("#{PANEL} section:nth-of-type(#{section})")

  test "the number at an author and at an institution is what there is after choosing it" do
    open FOUND
    assert_equal %w[Authors Institutions], all("#{PANEL} h4").map(&:text)
    [ *people(1).first(MOST), *people(2).first(MOST) ].each do |choice|
      open FOUND
      assert_step(to: choice.number) { choose(choice, within: PANEL) }
      assert_selector ".trail .chip", count: 2
      assert_selector "#{PANEL} button[data-filter=#{choice.filter.to_json}][aria-pressed=true]"
    end
  end

  test "two authors narrow to what both wrote, and the graph draws it" do
    open "/search/results"
    first = people(1).first
    assert_step(to: first.number) { choose(first, within: PANEL) }
    second = people(1).first
    assert_step(to: second.number) { choose(second, within: PANEL) }
    assert_selector ".trail .chip", count: 2
    assert_selector "#{PANEL} button[aria-pressed=true]", count: 2
    assert_step(to: second.number) { find("#{PANEL} a", text: "See them in the graph").click }
    assert_match %r{\A/search/graph\?}, address
    assert_selector ".graph canvas"
  end

  test "a name that is typed is found among those of the search, and narrows as the others do" do
    open FOUND
    last = all("#{PANEL} section:nth-of-type(1) button[data-filter]").last
    name, filter = last["data-tip"], last["data-filter"]
    fill_in "Author or institution", with: name.split.last
    click_button "Find"
    settled
    assert_selector "#{PANEL} button[data-filter=#{filter.to_json}]"
    all("#{PANEL} button[data-filter]").each { assert_match(/#{Regexp.escape(name.split.last)}/i, it["data-tip"]) }
    found = Choice.new(filter, find("#{PANEL} button[data-filter=#{filter.to_json}] .num").text.delete(",").to_i)
    assert_step(to: found.number) { choose(found, within: PANEL) }
  end

  def focused = page.evaluate_script("document.activeElement.dataset.filter ?? document.activeElement.tagName")

  test "the keyboard stays at the name in the People panel that it narrowed by" do
    open FOUND
    name = first(".others .people-found button[data-filter]")
    filter = name["data-filter"]
    assert_step { name.send_keys(:enter) }
    assert_selector ".people-panel:not([aria-busy]) button[aria-pressed=true]"
    assert_equal filter, focused
  end

  test "the People panel waits for nothing after a search that failed, and is filled by the next" do
    open FOUND
    assert_selector ".people-panel:not([aria-busy]) button[data-filter]"
    page.execute_script("window.asked = window.fetch; window.fetch = (to, ...more) => String(to).includes('/api/results') ? Promise.reject(new Error('The server is away.')) : asked(to, ...more)")
    first(".column button[data-filter]").click
    assert_selector ".tab [role=alert]", text: "The HTMseek server does not answer"
    assert_no_selector ".people-panel[aria-busy]"
    page.execute_script("window.fetch = window.asked")
    click_button "Try again"
    assert_selector ".people-panel:not([aria-busy]) button[data-filter]"
  end

  test "a team of the distributions narrows to what it wrote" do
    open "/search/charts"
    assert_selector "#{TEAMS} h3", text: "Who keeps coming back?"
    find("#{TEAMS} button", text: "Table").click
    row = first("#{TEAMS} table tbody tr")
    wrote = row.all("td")[1].text.to_i
    assert_step(to: wrote) { row.find("button").click }
    assert_selector ".trail .chip", count: 1
  end

  test "on a phone the people and the teams are not wider than the page" do
    resize NARROW
    open FOUND
    find(".narrower").click # the column, and People in it, is behind this button
    assert_selector "#{PANEL} button[data-filter]", minimum: 1
    assert_equal 0, overhang, "people"
    open "/search/charts?q=#{WORDS}"
    assert_selector TEAMS
    assert_equal 0, overhang, "teams"
  end
end
