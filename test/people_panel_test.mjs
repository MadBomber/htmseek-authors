// The panel of authors and institutions: what it asks, and what it says of an answer
import test from 'node:test';
import assert from 'node:assert/strict';
import { registerHooks } from 'node:module';

// The application, whose file for plugins the scripts import: the test in Ruby says where it is
const root = new URL(`file://${process.env.HTMSEEK_ROOT}/`);
registerHooks({ resolve: (name, context, next) => next(name.startsWith('/js/') ? new URL(`public${name}`, root).href : name, context) });

class Element {
  constructor(tag) { this.tag = tag; this.children = []; this.attributes = {}; }
  append(...all) { this.children.push(...all.map(one => one instanceof Element ? one : String(one))); } // as a browser does: 0 is "0"
  replaceChildren(...all) { this.children = all; }
  setAttribute(name, value) { this.attributes[name] = String(value); }
  removeAttribute(name) { delete this.attributes[name]; }
  querySelectorAll() { return []; }
  addEventListener(type, handler) { this[`on${type}`] = handler; }
}
globalThis.Node = Element;
globalThis.document = {
  getElementById: id => id === 'htmseek' ? { textContent: JSON.stringify({ collection: { slug: 'garden', path: '/c/garden' } }) } : null,
  createElement: tag => new Element(tag), head: { append() {} }, createTextNode: text => text, addEventListener() {},
  querySelector: () => null, querySelectorAll: () => [], body: { dataset: {} }, documentElement: { dataset: {} },
};

const { queryOf: read } = await import('/js/plugin.js');
const { address, lines, mount, update } = await import('../public/plugins/authors/people.js');
const text = node => typeof node === 'string' ? node : (node.children ?? []).map(text).join(' ');
const said = (answer, view = { find: '', more: '' }) => lines(answer, view).map(text).join(' ');
const none = { values: [], more: false };
const answer = changes => ({ corrected: null, limit: 1000, authors: none, institutions: { ...none, too_many: false }, ...changes });

test('the address carries what was typed and which list is long', () => {
  assert.equal(address({ find: '', more: '' }), '/api/x/authors/people');
  assert.equal(address({ find: 'Lee A', more: 'authors' }), '/api/x/authors/people?find=Lee+A&more=authors');
});

test('each name has its number, and words are said to be words', () => {
  const made = said(answer({
    authors: { values: [{ name: 'Ann Lee', count: 1200, filter: 'facet.authors.Ann Lee', on: false }], more: true },
    institutions: { values: [{ name: 'oslo', count: 3, filter: 'facet.institution.oslo', on: false, words: true }], more: false, too_many: false },
  }));
  assert.match(made, /Authors.*Ann Lee.*1,200.*More.*Institutions.*With “Oslo”.*3/);
});

test('too many documents are no institution, and nothing found is said', () => {
  assert.match(said(answer({ institutions: { ...none, too_many: true } })), /Narrow to 1,000 documents or fewer/);
  assert.match(said(answer({})), /None of these documents says who wrote it/);
  assert.match(said(answer({}), { find: 'zz', more: '' }), /called “zz”/);
});

test('too many to list and not all listed are two things, and what is left out is said', () => {
  const made = said(answer({
    authors: { ...none, large: [{ name: 'Ann Lee', count: 1200 }], unchecked: true },
    institutions: { ...none, too_many: true, unlisted: true, large: 2, long: 1 },
  }));
  assert.match(made, /Not all of these documents are listed/);
  assert.match(made, /Not every name/);
  assert.match(made, /more than 1,000 documents/);
  assert.match(made, /too long for an address/);
  assert.doesNotMatch(made, /Narrow to/);
});

// A panel on a search page: what is asked waits for the test to answer
function panel(string, answered = true) {
  const asked = [], element = new Element('div');
  const context = (text, ready = true) => ({
    item: null, query: read(text), answer: ready ? { meaning: { asked: read(text).meaning } } : null, narrow() {},
    ask: path => new Promise((resolve, reject) => asked.push({ path, resolve, reject })),
  });
  const given = context(string, answered);
  mount(element, given);
  const root = () => element.children[0];
  return {
    asked, element, context,
    waiting: () => 'data-waiting' in root().attributes,
    shows: () => text(root().children[1]),
    change: (text, ready) => update(element, context(text, ready)),
    answers: (nth, name) => asked[nth].resolve(answer({ authors: { values: [{ name, count: 1, filter: `facet.authors.${name}`, on: false }], more: false } })),
  };
}
const soon = () => new Promise(done => setImmediate(done));
const aborted = () => Object.assign(new Error('stopped'), { name: 'AbortError' });

test('nothing is asked before the search has its answer', async () => {
  const made = panel('q=shade&m=1', false);
  assert.equal(made.asked.length, 0);
  assert.ok(made.waiting());
  update(made.element, { ...made.context('q=shade&m=1'), answer: { meaning: { asked: false } } }); // the words alone
  assert.equal(made.asked.length, 0);
  made.change('q=shade&m=1');
  assert.equal(made.asked.length, 1);
  made.answers(0, 'Ann');
  await soon();
  assert.ok(!made.waiting());
  assert.match(made.shows(), /Ann/);
});

test('an answer that was overtaken draws nothing', async () => {
  const made = panel('q=a');
  made.change('q=b');
  made.answers(1, 'Bo');
  await soon();
  made.answers(0, 'Ann');
  await soon();
  assert.match(made.shows(), /Bo/);
  assert.doesNotMatch(made.shows(), /Ann/);
});

test('another page or order asks nothing again, but for what was stopped', async () => {
  const made = panel('q=a');
  made.answers(0, 'Ann');
  await soon();
  made.change('q=a&p=2', false);
  made.change('q=a&s=newest');
  assert.equal(made.asked.length, 1);
  assert.ok(!made.waiting());

  made.change('q=b', false);
  assert.ok(made.waiting());
  made.change('q=b');
  made.asked[1].reject(aborted()); // state.js stops it when the page is turned
  made.change('q=b&p=2');
  await soon();
  assert.equal(made.asked.length, 3);
  assert.ok(made.waiting());
  made.answers(2, 'Bo');
  await soon();
  assert.ok(!made.waiting());
});

test('after a search that failed it waits for nothing, and begins again with the next one', async () => {
  const made = panel('q=a');
  made.answers(0, 'Ann');
  await soon();
  made.change('q=b', false);
  assert.ok(made.waiting());
  update(made.element, { ...made.context('q=b', false), failed: 'The server did not answer.' });
  assert.ok(!made.waiting());
  assert.equal(made.shows(), '');
  made.change('q=b', false); // "Try again"
  assert.ok(made.waiting());
  made.change('q=b');
  made.answers(1, 'Bo');
  await soon();
  assert.ok(!made.waiting());
  assert.match(made.shows(), /Bo/);
});

test('going back before the answer came leaves what was there', async () => {
  const made = panel('q=a');
  made.answers(0, 'Ann');
  await soon();
  made.change('q=b');
  made.change('q=a');
  assert.ok(!made.waiting());
  made.answers(1, 'Bo');
  await soon();
  assert.match(made.shows(), /Ann/);
});

test('a chosen author leads to the graph of the search, and no other line does', () => {
  const line = on => ({ name: 'Ann Lee', count: 1, filter: 'facet.authors.Ann Lee', on });
  const view = { find: '', more: '', context: { query: read('f=facet.authors.Ann+Lee') } };
  const links = node => typeof node === 'string' ? [] : [...(node.tag === 'a' ? [node.attributes.href ?? node.href] : []), ...(node.children ?? []).flatMap(links)];
  const drawn = on => lines(answer({ authors: { values: [line(on)], more: false } }), view).flatMap(links);

  assert.deepEqual(drawn(true), ['#/search/graph?f=facet.authors.Ann+Lee']);
  assert.deepEqual(drawn(false), []);
});

test('who cannot be chosen is named with the number, and is no button', () => {
  const made = lines(answer({ authors: { values: [], more: false, large: [{ name: 'Ann Lee', count: 1200 }] } }), { find: '', more: '' });
  const tags = node => typeof node === 'string' ? [] : [node.tag, ...(node.children ?? []).flatMap(tags)];

  assert.match(made.map(text).join(' '), /Ann Lee\s+1,200/);
  assert.match(made.map(text).join(' '), /more than 1,000 documents/);
  assert.ok(!made.flatMap(tags).includes('button'));
});

test('where nobody is left out, nothing is drawn after the names', () => {
  const values = [{ name: 'Ann Lee', count: 5, filter: 'facet.authors.Ann Lee', on: false }];
  const drawn = lines(answer({ authors: { values, more: false, large: [], unchecked: false }, institutions: { ...none, too_many: true, large: 0, long: 0 } }), { find: '', more: '' });
  const leaves = node => typeof node === 'string' ? [node] : (node.children ?? []).flatMap(leaves);

  assert.deepEqual(drawn.flatMap(leaves), ['Authors', 'Ann Lee', '5', 'Institutions', 'Narrow to 1,000 documents or fewer to see where the authors work.']);
});

test('a number that is a minimum says so', () => {
  const values = [{ name: 'Ann Lee', count: 5, least: true, filter: 'facet.authors.Ann Lee', on: false }];

  assert.match(said(answer({ authors: { values, more: false, large: [] } })), /at least 5/);
});

test('a name that may be cut short has all of it in its tooltip, and no title, which a large pointer covers', () => {
  const made = lines(answer({ authors: { values: [{ name: 'Ann Lee', count: 2, filter: 'facet.authors.Ann Lee', on: false }], more: false, large: [{ name: 'Bo Reed', count: 2000 }] } }), { find: '', more: '' });
  const all = node => node instanceof Element ? [node, ...node.children.flatMap(all)] : [];
  const found = made.flatMap(all).filter(one => one.attributes['data-tip']);
  assert.deepEqual(found.map(one => [one.tag, one.attributes['data-tip']]), [['button', 'Ann Lee'], ['span', 'Bo Reed']]);
  assert.equal(made.flatMap(all).some(one => one.title || one.attributes.title), false);
});
