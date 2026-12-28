// Who wrote an article, in the drawer: each name leads to their articles
import { h } from '/js/ui.js';
import { whoAddress } from './people.js';

const FEW = 4;
const comma = names => names.map((name, i) => [i > 0 && ', ', h('a', { href: whoAddress(name), title: `Articles and interests of ${name}` }, name)]);

export function mount(element, { item: { people = [] } }) {
  if (!people.length) return;
  const line = h('p.people', comma(people.length > FEW ? people.slice(0, FEW - 1) : people));
  if (people.length > FEW) line.append(' and ', h('button.link', { type: 'button', onclick: () => line.replaceChildren(...comma(people).flat().filter(Boolean)) }, `${people.length - FEW + 1} others`));
  element.replaceChildren(line);
}
