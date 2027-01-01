// Who wrote what is searched, and where they work, below the column. The number
// at a name is how many documents there are after choosing it; a click narrows
// the search, and the find box looks for a name or an institution.
import { capital, count, h, href, plural, tipped } from '/js/plugin.js';

const PATH = '/api/x/authors/people';
const views = new WeakMap(); // element => what it shows

function style() {
  if (document.getElementById('style-authors')) return;
  document.head.append(Object.assign(document.createElement('link'), { id: 'style-authors', rel: 'stylesheet', href: '/plugins/authors/people.css' }));
}

export function mount(element, context) {
  style();
  // answered: of what is shown; pending: of the question that is on its way; key: the search, without page and order
  const view = { context, find: context.item?.q ?? '', more: '', turn: 0, key: null, answered: null, pending: null, gone: false };
  const input = h('input.field', { type: 'search', name: 'find', value: view.find, placeholder: 'Author or institution', 'aria-label': 'Author or institution', autocomplete: 'off', maxLength: 200 });
  const seek = () => { view.find = input.value.trim(); view.more = ''; refresh(view); };
  input.addEventListener('search', () => { if (!input.value && view.find) seek(); }); // the × of the field
  view.list = h('div.people-found', { 'aria-live': 'polite' });
  view.panel = h('div.people-panel', h('form', { role: 'search', onsubmit: event => { event.preventDefault(); seek(); } }, input, h('button.btn', { type: 'submit' }, 'Find')), view.list);
  views.set(element, view);
  element.replaceChildren(view.panel);
  return follow(view);
}

export function update(element, context) {
  const view = views.get(element);
  view.context = context;
  return follow(view);
}

export function unmount(element) {
  const view = views.get(element);
  if (view) view.gone = true;
}

// What counts for the panel: a page or an order shows the same documents
const search = query => query.sortedBy(null).toString();
const wanted = view => JSON.stringify([search(view.context.query), view.find, view.more]);
const question = view => JSON.stringify([view.context.query.toString(), view.find, view.more]);

// On the search page the results are asked for first: they need the visitor's allowance more, and a model
// reads the words once for both. Elsewhere there is no answer to wait for
const ready = ({ item, answer, query }) => Boolean(item || answer && (!query.meaning || !query.words || answer.meaning?.asked));

function follow(view) {
  const key = search(view.context.query);
  if (key !== view.key) { view.key = key; view.more = ''; }
  if (wanted(view) === view.answered) { // what is shown is of this search, and what else was asked is not wanted
    view.turn += 1;
    view.pending = null;
    return settle(view);
  }
  if (view.context.failed) return stop(view);
  wait(view);
  // state.js stops what runs when the address changes, also for another page; so the question is the whole query
  return ready(view.context) && question(view) !== view.pending ? refresh(view) : undefined;
}

// The search failed, so no answer comes: the page says so, and the names are of no search any more
function stop(view) {
  view.turn += 1;
  view.pending = view.answered = null;
  view.list.replaceChildren();
  settle(view);
}

// Until its answer is there the names stay, without their numbers, and show what is chosen now
function wait(view) {
  view.panel.setAttribute('data-waiting', '');
  view.panel.setAttribute('aria-busy', 'true');
  mark(view);
}

function settle(view) {
  view.panel.removeAttribute('data-waiting');
  view.panel.removeAttribute('aria-busy');
  mark(view);
}

function mark({ list, context }) {
  for (const line of list.querySelectorAll('[data-filter]')) line.setAttribute('aria-pressed', String(context.query.has(line.dataset.filter)));
}

// An answer that was overtaken by a later question draws nothing
async function refresh(view) {
  wait(view);
  const turn = ++view.turn, asked = wanted(view);
  view.pending = question(view);
  let shown, answered = asked;
  try {
    shown = lines(await view.context.ask(address(view)), view);
  } catch (error) {
    if (error.name === 'AbortError') { // update() asks again
      if (turn === view.turn) view.pending = null;
      return;
    }
    shown = [h('p.quiet', { role: 'alert' }, error.message)];
    answered = null;
  }
  if (turn !== view.turn || view.gone) return;
  view.pending = null;
  view.answered = answered;
  draw(view.list, shown);
  settle(view);
}

// The name with the focus keeps it: the browser would begin at the top of the page again
function draw(list, shown) {
  const active = document.activeElement, filter = active && list.contains(active) ? active.dataset.filter : null;
  list.replaceChildren(...shown);
  if (filter) [...list.querySelectorAll('[data-filter]')].find(line => line.dataset.filter === filter)?.focus({ preventScroll: true });
}

/** The address of the panel's answer. The query is added by ask() */
export function address({ find, more }) {
  const own = new URLSearchParams(Object.entries({ find, more }).filter(([, value]) => value)).toString();
  return own ? `${PATH}?${own}` : PATH;
}

/** @returns what the panel says of an answer */
export function lines(answer, view) {
  const { authors, institutions, corrected, limit } = answer;
  const some = authors.values.length + institutions.values.length > 0;
  const left = authors.large ?? [];
  const hidden = left.length || authors.unchecked || institutions.large || institutions.long || institutions.unchecked;
  return [
    corrected && h('p.quiet', `Nothing is called “${view.find}”. This is for “${corrected}”.`),
    group('authors', 'Authors', authors, view, [
      left.length > 0 && `These have more than ${plural(limit, 'document')} in this collection and cannot be chosen:`,
      authors.unchecked && 'Not every name that was found has been counted. Type more of it.',
    ], authors.values.some(value => value.on) && graph(view), left.length > 0 && leftLines(left)),
    group('institutions', 'Institutions', institutions, view, [
      institutions.too_many && !institutions.unlisted && `Narrow to ${plural(limit, 'document')} or fewer to see where the authors work.`,
      institutions.unlisted && 'Not all of these documents are listed, so where the authors work is not counted.',
      institutions.large && leftOut(institutions.large, limit),
      institutions.unchecked && 'With search by meaning, what you typed is not counted as a place of work.',
      institutions.long && `Affiliations too long for an address, left out: ${count(institutions.long)}. Find a word of them.`,
    ]),
    !some && !hidden && (view.find || !institutions.too_many) && h('p.quiet', view.find ? `None of these documents has an author or institution called “${view.find}”.` : 'None of these documents says who wrote it.')
  ].filter(Boolean);
}

const leftOut = (number, limit) => `Left out, as a filter cannot hold them: ${count(number)} with more than ${plural(limit, 'document')} in this collection.`;

// The graph of the search that is narrowed by the author
const graph = ({ context }) => h('p', h('a', { href: href({ tab: 'graph', query: context.query }) }, 'See them in the graph'));

// Who cannot be chosen: a name and its number, and nothing to click. A name may be cut short, here and at a button: its
// tooltip has all of it
const leftLines = people => h('ul', people.map(person => h('li', tipped(h('span.value', h('span', person.name), h('span.num', number(person))), person.name))));

const number = ({ count: documents, least }) => (least ? `at least ${count(documents)}` : count(documents));

function group(name, title, { values, more }, view, notes, link, after) {
  const said = notes.filter(Boolean);
  if (!values.length && !said.length) return null;
  const longer = () => { view.more = name; refresh(view); };
  return h('section', h('h4', title), h('ul', values.map(value => h('li', button(value, view)))), said.map(note => h('p.quiet', note)), after, link,
    more && view.more !== name && h('button.btn.bare.more', { type: 'button', onclick: longer }, 'More'),
    more && view.more === name && h('p.quiet', `The first ${count(values.length)}. Find a name to see others.`));
}

const button = ({ name, count: documents, least, filter, on, words }, view) =>
  tipped(h('button.value', { type: 'button', 'data-filter': filter, 'aria-pressed': String(on), onclick: () => view.context.narrow(filter) },
    h('span', words ? `With “${capital(name)}”` : name), h('span.num', number({ count: documents, least }))), name);
