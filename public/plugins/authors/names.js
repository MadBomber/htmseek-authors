// Who wrote a document, in the drawer: each name leads to the search narrowed by it
import { href } from '/js/state.js';
import { h } from '/js/ui.js';

const FEW = 4;

export function mount(element, { item: { people = [] }, query, filter }) {
  if (!people.length) return;
  const link = name => h('a', { href: href({ query: query.with(filter('facet', 'authors', name)) }), title: `Documents by ${name}` }, name);
  const comma = names => names.map((name, i) => [i > 0 && ', ', link(name)]);
  const line = h('p.people', comma(people.length > FEW ? people.slice(0, FEW - 1) : people));
  if (people.length > FEW) line.append(' and ', h('button.link', { type: 'button', onclick: () => line.replaceChildren(...comma(people).flat().filter(Boolean)) }, `${people.length - FEW + 1} others`));
  element.replaceChildren(line);
}
