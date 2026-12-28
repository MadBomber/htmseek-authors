// Who wrote what is searched, and where they work, below the column. The number
// at a name is how many documents there are after choosing it; a click narrows
// the search, and the find box looks for a name or an institution.
import { capital, count, h, plural } from '/js/ui.js';

const PATH = '/api/x/authors/people';
const views = new WeakMap(); // element => what it shows

function style() {
  if (document.getElementById('style-authors')) return;
  document.head.append(Object.assign(document.createElement('link'), { id: 'style-authors', rel: 'stylesheet', href: '/plugins/authors/people.css' }));
}

export function mount(element, context) {
  style();
  const view = { context, find: context.item?.q ?? '', more: '', turn: 0, failed: false, gone: false };
  const input = h('input.field', { type: 'search', name: 'find', value: view.find, placeholder: 'Author or institution', 'aria-label': 'Author or institution', autocomplete: 'off', maxLength: 200 });
  const seek = () => { view.find = input.value.trim(); view.more = ''; refresh(view); };
  input.addEventListener('search', () => { if (!input.value && view.find) seek(); }); // the × of the field
  view.list = h('div.people-found', { 'aria-live': 'polite' });
  view.panel = h('div.people-panel', h('form', { role: 'search', onsubmit: event => { event.preventDefault(); seek(); } }, input, h('button.btn', { type: 'submit' }, 'Find')), view.list);
  views.set(element, view);
  element.replaceChildren(view.panel);
  return refresh(view);
}

export function update(element, context) {
  const view = views.get(element), before = view.context.query;
  view.context = context;
  if (context.query.toString() === before.toString() && !view.failed) return undefined;
  view.more = '';
  return refresh(view);
}

export function unmount(element) {
  const view = views.get(element);
  if (view) view.gone = true;
}

/** The address of the panel's answer. The query is added by ask() */
export function address({ find, more }) {
  const own = new URLSearchParams(Object.entries({ find, more }).filter(([, value]) => value)).toString();
  return own ? `${PATH}?${own}` : PATH;
}

// Until its answer is there the names stay, without their numbers, and show what is chosen now.
// An answer that was overtaken by a later question draws nothing.
async function refresh(view) {
  const turn = ++view.turn, { context } = view;
  view.failed = false;
  view.panel.setAttribute('data-waiting', '');
  view.panel.setAttribute('aria-busy', 'true');
  for (const line of view.list.querySelectorAll('[data-filter]')) line.setAttribute('aria-pressed', String(context.query.has(line.dataset.filter)));
  let shown;
  try {
    shown = lines(await context.ask(address(view)), view);
  } catch (error) {
    if (error.name === 'AbortError') return; // the search is another one, and update() asks again
    shown = [h('p.quiet', { role: 'alert' }, error.message)];
    view.failed = true;
  }
  if (turn !== view.turn || view.gone) return;
  view.list.replaceChildren(...shown);
  view.panel.removeAttribute('data-waiting');
  view.panel.removeAttribute('aria-busy');
}

/** @returns what the panel says of an answer */
export function lines(answer, view) {
  const { authors, institutions, corrected, limit } = answer;
  const some = authors.values.length + institutions.values.length > 0;
  return [
    corrected && h('p.quiet', `Nothing is called “${view.find}”. This is for “${corrected}”.`),
    group('authors', 'Authors', authors, view),
    group('institutions', 'Institutions', institutions, view,
      institutions.too_many && h('p.quiet', `Narrow to ${plural(limit, 'document')} or fewer to see where the authors work.`)),
    !some && !institutions.too_many && h('p.quiet', view.find ? `None of these documents has an author or institution called “${view.find}”.` : 'None of these documents says who wrote it.')
  ].filter(Boolean);
}

function group(name, title, { values, more }, view, note) {
  if (!values.length && !note) return null;
  const longer = () => { view.more = name; refresh(view); };
  return h('section', h('h4', title), h('ul', values.map(value => h('li', button(value, view)))), note,
    more && view.more !== name && h('button.btn.bare.more', { type: 'button', onclick: longer }, 'More'),
    more && view.more === name && h('p.quiet', `The first ${count(values.length)}. Find a name to see others.`));
}

const button = ({ name, count: documents, filter, on, words }, view) =>
  h('button.value', { type: 'button', title: name, 'data-filter': filter, 'aria-pressed': String(on), onclick: () => view.context.narrow(filter) },
    h('span', words ? `With “${capital(name)}”` : name), h('span.num', count(documents)));
