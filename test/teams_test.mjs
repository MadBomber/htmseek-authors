// What a mark of the chart of teams narrows to
import test from 'node:test';
import assert from 'node:assert/strict';
import { registerHooks } from 'node:module';

// The application, whose file for plugins the scripts import: the test in Ruby says where it is
const root = new URL(`file://${process.env.HTMSEEK_ROOT}/`);
registerHooks({ resolve: (name, context, next) => next(name.startsWith('/js/') ? new URL(`public${name}`, root).href : name, context) });

const told = { collection: { slug: 'garden', path: '/c/garden' }, views: {}, wording: {}, vocabularies: [] };
globalThis.location = { hash: '' };
globalThis.document = {
  getElementById: id => id === 'htmseek' ? { textContent: JSON.stringify(told) } : null, addEventListener() {},
  querySelector: () => null, querySelectorAll: () => [], body: { dataset: {} }, documentElement: { dataset: { theme: 'light' } },
  createElement: () => ({ getContext: () => ({ measureText: text => ({ width: text.length * 6 }) }) }),
};

const { filterOf, chart } = await import('../public/plugins/authors/teams.js');

const filter = (kind, key, value) => `${kind}.${key}.${value}`;
const team = (size, from = 1) => ({ name: 'Bo', authors: 2, people: [{ name: 'Ann Bo', count: size }], articles: Array.from({ length: size }, (_none, at) => ({ id: from + at, date: '2001-01-01', title: 'A' })) });

test('a team narrows to all of its documents, or not at all', () => {
  assert.equal(filterOf(team(3), filter), 'only..1-2-3');
  assert.equal(filterOf(team(100), filter).split('-').length, 100);
  assert.equal(filterOf(team(101), filter), null);
  assert.equal(filterOf(team(70, 1_000_000), filter), null); // the numbers do not fit in one filter
});

test('a team that cannot narrow says why, and a click on it does nothing', () => {
  const asked = [];
  chart.click({ team: team(101) }, { narrow: one => asked.push(one), filter });
  assert.deepEqual(asked, []);
  assert.match(chart.about, /too many/);
});

test('of the first documents only is said also when there are no teams', () => {
  assert.match(chart.none({ dated: 1000, alone: 1000, first: 1000 }), /first 1,000/);
  assert.doesNotMatch(chart.none({ dated: 3, alone: 3, first: null }), /first/);
});

test('the authors of a document that has very many are said to be cut', () => {
  const data = { rows: [team(3)], dated: 3, alone: 0, first: null, cut: 2, most: 50 };
  assert.match(chart.says(data).join(''), /first 50 authors/);
});
