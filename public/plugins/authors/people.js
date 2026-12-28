// Search by who wrote an article or where its authors work:
// #/search?in=authors.people&q=crnic, and &name=Ann Lee for one of the authors found.
import { focus, on, select, state } from '/js/bus.js';
import { capital, count, h, mark, plural, thing } from '/js/ui.js';
import { entityThing, list, typeColor } from '/js/drawer/parts.js';
import { panelAddress } from '/js/search/panels.js';

export const whoAddress = (who, name) => panelAddress('authors.people', who, name ? { name } : {});

const left = new Map(); // element => what stops it

function style() {
  if (document.getElementById('style-authors')) return;
  document.head.append(Object.assign(document.createElement('link'), { id: 'style-authors', rel: 'stylesheet', href: '/plugins/authors/people.css' }));
}

export async function mount(element, { api, item }) {
  style();
  const who = item.q, name = item.params.name, asked = new AbortController();
  const input = h('input.field.question', { type: 'search', name: 'q', value: who, placeholder: 'An author’s name, an institute, a university, a city', 'aria-label': 'Author or institution', autocomplete: 'off', maxLength: 200 });
  const answer = h('div.who', { 'aria-live': 'polite' });
  element.replaceChildren(h('p.quiet', 'Find articles by who wrote them, or where the authors work, and see what they are about.'),
    h('form.ask', { role: 'search', onsubmit: event => { event.preventDefault(); const typed = input.value.trim(); if (typed) location.hash = whoAddress(typed); } },
      h('div.line', input, h('button.btn.primary', { type: 'submit' }, 'Search'))),
    answer);
  const paint = () => answer.querySelectorAll('.found-article').forEach(row => row.toggleAttribute('data-open', state.selection?.kind === 'article' && state.selection.id === Number(row.dataset.id)));
  const silent = on('selection', paint);
  left.set(element, () => { asked.abort(); silent(); });
  if (!who) { answer.append(h('p.quiet', 'A surname with initials will do, or one telling word of an institution.')); input.focus({ preventScroll: true }); return; }

  answer.append(h('div.wait', h('i'), h('i')));
  try {
    show(answer, who, await api(`/api/x/authors?${new URLSearchParams(name ? { q: who, name } : { q: who })}`, { signal: asked.signal }));
    paint();
  } catch (error) {
    if (error.name !== 'AbortError') answer.replaceChildren(h('div.empty', { role: 'alert' }, h('p', error.message)));
  }
}

export function unmount(element) {
  left.get(element)?.();
  left.delete(element);
}

/** For the search by text: whether an author or an institution is called that */
export async function hint(q, { api }) {
  if (q.length > 200) return null;
  const { articles } = await api(`/api/x/authors/count?${new URLSearchParams({ q })}`);
  return articles > 0 ? `${plural(articles, 'article')} by an author or institution called “${q}”` : null;
}

function show(el, who, found) {
  if (!found.shown) {
    el.replaceChildren(h('div.empty', h('p', `No author or institution here has “${who}” in its name.`), h('p.quiet', 'Try only the surname, or one telling word of the institution.')));
    return;
  }
  const { shown } = found, choices = (found.institution ? 1 : 0) + found.authors_found;
  el.classList.toggle('single', choices < 2);
  el.replaceChildren(...[
    found.corrected && h('p.corrected', { role: 'status' }, `Nothing here is called “${who}”. This is for `, h('strong', found.words), '.'),
    choices > 1 && h('nav.found', { 'aria-label': 'Found' },
      found.institution && [h('h2', 'Institutions'), choice(whoAddress(who), `With “${found.corrected ? found.words : who}”`, found.institution.articles, plural(found.institution.authors, 'author'), shown.kind === 'institution')],
      found.authors.length > 0 && [h('h2', 'Authors', h('small.num', count(found.authors_found))),
        found.authors.map(one => choice(whoAddress(who, one.name), one.name, one.articles, one.place, shown.kind === 'author' && shown.name === one.name)),
        found.authors_found > found.authors.length && h('p.quiet', `The first ${found.authors.length} are listed. Add a first name or initials to see others.`)]),
    details(shown, found.corrected ? found.words : who)
  ].filter(Boolean));
}

const choice = (href, name, articles, note, current) =>
  h('a.choice', { href, 'aria-current': current ? 'true' : null }, h('span', name), h('small.num', plural(articles, 'article')), note && h('small.place', { title: note }, note));

function details(it, who) {
  const ids = it.articles.map(article => article.id), author = it.kind === 'author', name = author ? it.name : `Institutions with “${who}”`;
  const label = author ? `by ${it.name}` : `from “${who}”`;
  return h('section.person',
    h('header', h('h2', name), author && it.spellings.length > 0 && h('p.quiet', 'Also written ', it.spellings.join(', ')),
      h('div.do', h('button.btn', { type: 'button', onclick: () => focus(ids, label) }, mark('article'), `Light up ${plural(ids.length, 'article')}`),
        h('a.btn', { href: '#/graph?focus=1', onclick: () => { select(null); focus(ids, label); } }, 'See them in the graph'))),
    h('div.sides',
      h('div', part(author ? 'Interests' : 'What is studied there', interests(it.interests, ids.length)),
        !author && part(`Authors there (${count(it.authors.length)})`, list(it.authors, one => h('div.row', h('a', { href: whoAddress(one.name) }, one.name), h('small.num', plural(one.articles, 'article'))), { first: 10, className: 'rows', what: 'authors' })),
        part(author ? 'Works at' : 'As the authors wrote it', it.places.length ? list(it.places, place => place, { first: 3, className: 'places' }) : h('p.quiet', 'Its sources do not say.'))),
      h('div', part(`Articles (${count(ids.length)})`, list(it.articles, article =>
        h('button.found-article', { type: 'button', 'data-id': article.id, onclick: () => select('article', article.id) }, mark('article'), h('span', article.name), h('small', [article.venue, article.year].filter(Boolean).join(', '))), { first: 10, className: 'articles', what: 'articles' })))));
}

const part = (title, ...content) => h('section.piece', h('h3', title), content);

function interests({ topics, entities, tags }, all) {
  if (!topics.length && !entities.length && !tags.length) return h('p.quiet', 'Nothing is known about the content yet.');
  const row = (made, color) => one => h('div.row', made(one), all > 1 && h('span.track', { title: `${one.articles} of ${plural(all, 'article')}` }, h('i', { style: { width: `${one.articles / all * 100}%`, background: color(one) } })), all > 1 && h('small.num', `${one.articles} of ${all}`));
  const block = (title, items, make) => items.length > 0 && h('div.interest', h('h4', title), list(items, make, { first: 6, className: 'rows' }));
  return [
    block('Topics', topics, row(one => thing('topic', one.id, capital(one.name)), () => 'var(--ink-2)')),
    block('Named in the articles', entities, row(entityThing, one => typeColor(one.type))),
    block('Filed under', tags, row(one => thing('tag', one.id, capital(one.name)), () => 'var(--tag)'))
  ];
}
