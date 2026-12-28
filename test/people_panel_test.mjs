// The panel of authors and institutions: what it asks, and what it says of an answer
import test from 'node:test';
import assert from 'node:assert/strict';
import { registerHooks } from 'node:module';

const root = new URL('../../../', import.meta.url);
registerHooks({ resolve: (name, context, next) => next(name.startsWith('/js/') ? new URL(`public${name}`, root).href : name, context) });

class Element {
  constructor(tag) { this.tag = tag; this.children = []; this.attributes = {}; }
  append(...all) { this.children.push(...all); }
  setAttribute(name, value) { this.attributes[name] = String(value); }
  addEventListener(type, handler) { this[`on${type}`] = handler; }
}
globalThis.Node = Element;
globalThis.document = {
  getElementById: id => id === 'htmseek' ? { textContent: JSON.stringify({ collection: { slug: 'garden', path: '/c/garden' } }) } : null,
  createElement: tag => new Element(tag), createTextNode: text => text, addEventListener() {},
  querySelector: () => null, querySelectorAll: () => [], body: { dataset: {} }, documentElement: { dataset: {} },
};

const { address, lines } = await import('../../../plugins/authors/public/plugins/authors/people.js');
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
