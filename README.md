# htmseek-authors

**This gem is a plugin for [HTMseek](https://github.com/MadBomber/htmseek)**, a Rails application that reads documents into an [HTM](https://github.com/MadBomber/htm) memory and lets you search them. It adds who wrote the documents, and where they work.

A source of HTMseek may say who wrote a document, and at which institutions. With this plugin a collection can be asked by that:

- **One person, however the name is written.** *Ann B Lee*, *A B Lee* and *A Lee* are one person when they share a co-author. A workplace does not join spellings, and two people whose names are written the same are one person (`lib/htmseek/authors/people.rb`).
- **Two filters** for a search: by an author, and by the words of an institution. A source has no list of institutions, only what each author wrote, so an institution is every affiliation that has all of the words.
- **People**, a panel beside what a search found: who wrote it and where, with a field that finds a name, an institution or words, and corrects a misspelt name.
- **Authors**, the names in a document's drawer, each a link to that person's documents. It takes the place of HTMseek's own list of people.
- **Teams**, a chart of who keeps writing together, over the years.
- **The Graph tab** finds its people through this plugin's facet.

It has no tables and asks nothing of the network. It reads what HTMseek keeps of a document's people, whichever source or enricher gave them; an enricher that is of no use without it says `needs_extension: "authors"`.

What you see of it in HTMseek, and how spellings are put together, is in [the manual of this plugin](docs/manual.md).

## Which HTMseek

HTMseek is an application and no gem, so this gem cannot name it as a dependency. Its version says which: the first two numbers are HTMseek's, so 0.4.x is for HTMseek 0.4, and HTMseek does not start with a plugin of another 0.x. The third number is this gem's own. Version 0.4.0 is built against HTMseek's branch `develop` as of 2026-12-31, the state in which the last of its plugins became a gem. It uses only what HTMseek's guide lists as public (`docs/writing-plugins/api.md` there), and `test/names_test.rb` holds it to that.

It needs Ruby 4.1 or later, as HTMseek does, and no other gem.

## Installing

HTMseek's own `Gemfile` names this gem, in its group `plugins`. So an installation of HTMseek has it after

```sh
bundle install
```

and there is nothing else to do: **Plugins** in HTMseek lists *Authors*.

The gem is not released on rubygems.org. Bundler fetches it from this repository.

To run HTMseek without it, say so: `HTMSEEK_PLUGINS=plugins:-authors`. The word `plugins` stands for all that comes with HTMseek. Without it the search has no filters by author and institution, and the drawer shows HTMseek's own list of people. HTMseek's manual has the rest, under *Managing > Plugins*.

## What is in it

It is a Rails engine as well as a library, and HTMseek takes each part from this folder:

- `lib/` is the library and the registration (`lib/htmseek-authors.rb`).
- `app/controllers` and `config/routes.rb` are the engine. HTMseek mounts its two addresses in every collection, `/c/<collection>/api/x/authors/people` and `…/teams`.
- `public/plugins/authors` has the three scripts and the style sheet. HTMseek serves them below `/plugins/authors/`. They import one file of HTMseek, `/js/plugin.js`, and nothing else of it.

## Known gaps

- **Four hints are still `title` attributes**, which a large mouse pointer covers: the link of a name in the drawer (`names.js`), a name that is cut short and the button of a value in the panel (`people.js`), and the note at a team that is too large to narrow to (`teams.js`). HTMseek's own tooltips keep clear of the pointer, and they are not part of what a plugin may import. When `/js/plugin.js` has them, these four change. The marks of the chart have HTMseek's tooltips already, as every chart has.

## Working on it

Clone it beside a checkout of HTMseek, and have HTMseek take the plugin from your folder and not from its bundle:

```sh
git clone https://github.com/MadBomber/htmseek.git
git clone https://github.com/MadBomber/htmseek-authors.git
cd htmseek
HTMSEEK_PLUGINS=plugins:../htmseek-authors bin/dev
```

`plugins` stands for all that comes with HTMseek, its folder `plugins/` and the plugin gems of its bundle. A plugin in a folder is taken before the gem of the same name, so this is HTMseek as it is, with the authors from your folder: the library, the engine and the files in `public/`.

### Tests

The tests run inside HTMseek, with HTMseek's gems. They are HTMseek's own tasks, run in its folder and given this one:

```sh
cd ../htmseek
bin/rails "htmseek:test:plugin[../htmseek-authors]"                       # this plugin's own tests: the library, the scripts, the contract of its views, and the names
bin/rails "htmseek:test:installed[../htmseek-authors]"                    # HTMseek's tests of this plugin as it is installed, with this folder in the place of the gem
bin/rubocop --config ../htmseek-authors/.rubocop.yml ../htmseek-authors   # HTMseek's RuboCop, in its style
```

In the owner's workspace the same three are `asgard test_check`, `asgard installed_check` and `asgard rubocop_check`, run in this folder; `HTMSEEK_APP` names the checkout of HTMseek for them, and without it `../htmseek` is taken. They are in `.loki`, which belongs to that workspace and needs its shared task files, so it does nothing elsewhere. There is no Rakefile.

There are two kinds, and both are needed before a change is merged:

- **This plugin's own** are in `test/` here. They load the application, because the stand-in for a search that HTMseek gives to plugins (`Htmseek::Contracts::Searches`) is made of its classes. On a development machine that asks no database; where the application loads all of its code at once, as under CI, it does. The tests of the scripts (`test/*.mjs`) run with Node, and are skipped where it is not installed.
- **Those of HTMseek with this plugin installed** are in `test/installed/`. Each file there begins with a guard: in a run of this plugin's own tests it is one skipped test, which says so, and it asks for no database. They are: the two endpoints, the marks of the chart, the people of the Graph tab, two collections side by side, and the panel and the chart in a real browser. They need HTMseek's test database, and the last needs Chrome. The same run holds this folder to HTMseek's rules for every plugin's files: no colour is written out, no view lights anything up, nothing of a search is kept in the browser.

Set the database up once, as HTMseek's README says, with a service name of your own so that no real data is touched:

```sh
cd ../htmseek
export HTMSEEK_SERVICE_NAME=htmseekauthors
RAILS_ENV=test bin/rails db:test:prepare htmseek:database htmseek:fixture:load
```

One file by itself, in HTMseek's folder:

```sh
cd ../htmseek
HTMSEEK_PLUGINS=test/fixtures/plugins:../htmseek-authors RUBYLIB=lib bin/rails test ../htmseek-authors/test/people_test.rb
```

No test asks the network. Some of the names that the tests put together are those of authors of published articles, as public PubMed records spell them in several ways, which is what this plugin is for; HTMseek's own tests had them before. The others are made up, and nothing else in the tests is of a real person.

CI checks HTMseek out at `develop` beside this repository, prepares its database and runs the same three commands, the second without the tests in a browser (`HTMSEEK_BROWSER_TESTS=no`): the runner's Chrome has no WebGL, which HTMseek's pages need. It runs for every pull request and every push to `main`, once a week, and when it is started by hand, then against any branch of HTMseek (`htmseek_ref`).

## Changing it

HTMseek's `Gemfile.lock` names one revision of this gem; `main` may be ahead of it. A change that needs a change of HTMseek too is proved by starting CI by hand against HTMseek's branch, and is merged here first. HTMseek's manual says how, under *Writing a plugin > The gem*.

- **The addresses and the names of the views are kept.** `authors.people`, `authors.names` and `authors.teams` are in the addresses that people have saved, and so are the filters `facet.authors.<name>` and `facet.institution.<words>`.
- **The version number does nothing by itself here.** HTMseek asks a source again for what it refused when the version of the source's plugin changes; this plugin has no source.

## Releasing

Nothing is released yet. A release is `asgard release` in the owner's workspace, on `main`: every quality gate, the package in `pkg/`, the tag `v<version>`, and the push to rubygems.org.
HTMseek's manual has the whole procedure and what HTMseek's `Gemfile` does afterwards, under *Writing a plugin > The gem*.

## Licence

MIT, see [LICENSE](LICENSE).
