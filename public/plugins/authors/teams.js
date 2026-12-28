// Who keeps writing together, among the documents of the search
import { asView } from '/js/observatory/extension.js';
import { h } from '/js/ui.js';
import { ARTICLE, INK, FIELD, SPAN, fit, count, list, day } from '/js/observatory/parts.js';

const MOST = 100, LONGEST = 500; // documents and characters of one "only", see query.js

/** What a click on a team narrows by: all of its documents. null when one filter cannot name them all */
export function filterOf(team, filter) {
  const ids = team.articles.map(a => a.id).join('-');
  return team.articles.length <= MOST && ids.length <= LONGEST ? filter('only', '', ids) : null;
}

const narrows = team => filterOf(team, () => true) !== null;
const narrowTo = (team, context) => narrows(team) && context.narrow(filterOf(team, context.filter));
const ofFirst = teams => teams.first ? ` Of the first ${count(teams.first)} only: narrow the search to see the teams of all.` : '';
const ofVeryMany = teams => teams.cut ? ` Of those with very many authors (${count(teams.cut)}), only the first ${teams.most} authors are counted.` : '';

export const rowsOf = teams => ({
  spans: teams.rows.map((t, at) => ({ at, name: t.name, authors: t.authors, from: t.articles[0].date, to: t.articles.at(-1).date,
    narrows: narrows(t), hint: narrows(t) ? 'Click to see only these' : 'Too many documents to narrow to' })),
  dots: teams.rows.flatMap(t => t.articles.map(a => ({ team: t.name, article: a.id, title: a.title, date: a.date, when: day(a.date) })))
});

export const chart = {
  name: 'teams',
  title: 'Who keeps coming back?',
  about: 'Those who share an author, directly or through another one, are one team, named after its most frequent authors. A team narrows the search to what it wrote, unless that is too many documents to name: narrow the search first. A dot opens what it stands for.',
  empty: teams => !teams.rows.length,
  none: teams => (teams.dated ? `No three of these are linked by a shared author. ${count(teams.alone)} of ${count(teams.dated)} share none with any other.` : 'Nothing here names its authors and a date.') + ofFirst(teams) + ofVeryMany(teams),
  says: teams => [`${count(teams.alone)} of the ${count(teams.dated)} share no author with another. The largest team, around ${list(teams.rows[0].name.split(', '))}, wrote ${count(teams.rows[0].articles.length)}.`,
    ofFirst(teams), ofVeryMany(teams)],
  spec({ data, width }) {
    const { spans, dots } = rowsOf(data), room = Math.min(220, width * .42), names = Object.fromEntries(spans.map(s => [s.name, fit(s.name, room - 14)]));
    const y = field => ({ field, type: 'nominal', title: null, scale: { domain: spans.map(s => s.name) }, axis: { labelExpr: `(${JSON.stringify(names)})[datum.value]`, labelColor: INK, labelLimit: room, minExtent: room, maxExtent: room, labelPadding: 14 } });
    const x = field => ({ field, type: 'temporal', title: null, axis: { format: '%Y', grid: true, ticks: false, domain: false, tickCount: { interval: 'year', step: width < 640 ? 2 : 1 }, labelOverlap: true } });
    return {
      width: Math.max(60, width - room - 24), height: { step: 34 }, datasets: { spans: spans.map(span => ({ ...span, team: data.rows[span.at] })), dots },
      layer: [
        { data: { name: 'spans' }, mark: { type: 'rule', strokeWidth: 5, color: SPAN, cursor: { expr: "datum.narrows ? 'pointer' : 'default'" } }, encoding: { x: x('from'), x2: { field: 'to' }, y: y('name'),
          tooltip: [{ field: 'name', title: 'title' }, { field: 'authors', title: 'Authors' }, { field: 'hint', title: 'This team' }] } },
        { data: { name: 'dots' }, mark: { type: 'circle', size: 150, color: ARTICLE, stroke: FIELD, strokeWidth: 2, cursor: 'pointer', opacity: 1 }, encoding: { x: x('date'), y: y('team'),
          tooltip: [{ field: 'title', title: 'title' }, { field: 'when', title: 'Published' }] } }
      ]
    };
  },
  click: (datum, context) => datum.article ? context.open('article', datum.article) : datum.team?.articles && narrowTo(datum.team, context),
  table: (teams, context) => ({ head: ['Team', 'Documents', 'Authors', 'Most frequent authors'], rows: teams.rows.map(t =>
    [narrows(t) ? h('button.link', { type: 'button', onclick: () => narrowTo(t, context) }, t.name) : h('span', { title: 'Too many documents to narrow to' }, t.name), t.articles.length, t.authors, t.people.map(p => `${p.name} (${p.count})`).join(', ')]) })
};

const view = asView(chart, '/api/x/authors/teams');
export const mount = view.mount;
export const update = view.update;
export const unmount = view.unmount;
