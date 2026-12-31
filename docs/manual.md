# Authors in HTMseek: manual

This plugin lets you search by who wrote the documents and where they work. It adds a panel, **People**, to Search; two filters, by an author and by an institution; the names in a document's drawer as links; and a chart, **Teams**, of who keeps writing together. It puts the different spellings of one name together as one person.

It is not a source: it brings no documents and has no form on the Sources page. It has no settings of its own, keeps no data of its own, asks nothing of the network and calls no model.

HTMseek's manual is the folder `docs/` of [its repository](https://github.com/MadBomber/htmseek); the pages named here are pages of it.

## What it needs

- **Documents that say who wrote them.** The plugin reads the people that HTMseek keeps with each document: names, in the order the document gives them, and for each name the places of work, if any. Whether a document has them depends on its source; see the manual of that source. Where no document names anybody, the panel has nobody to show.
- Nothing outside HTMseek: no program, no key, no network access.
- No other plugin. The PubMed plugin's enricher *Affiliations*, which asks PubMed where each author works, runs only while this plugin is installed.

## What appears, and where

| Where | What |
|---|---|
| **Search**, below the column of counts | the panel **People**: a field to find somebody, the list **Authors** and the list **Institutions** |
| Above the results, and in the address | the filters **Authors: …** and **Institution: …** |
| The drawer of a document | its authors, each name a link to that person's documents |
| The **Distributions** tab of a search | the chart **Who keeps coming back?** (Teams) |
| The **Graph** tab of a search | authors that documents share, one mark for a person however the name is spelled |
| **Plugins**, under **Extensions** | the card **Authors**, with its facets (Authors, Institution) and its views (People, Authors, Teams) |

All of it is there in every collection, whatever its domain and its sources.

## The panel People

The panel shows who wrote the documents that the search finds now, and where they work. It follows the search: every word, filter and year you add changes it.

**The number beside a line is how many documents are left when you choose it.** A click on a line narrows the search by it. A click on a chosen line takes it away again. What is chosen stands first in its list, and is marked.

Each list shows as many lines as the lists of the column do. That is HTMseek's setting `column_values`: 6 unless it was changed, 3 at least, 30 at most. Those with the most documents come first. **More** shows up to 100 lines of that list, beside what is chosen. If there are still more, the panel says how many it shows, such as "The first 100. Find a name to see others."

While the panel waits for an answer, the names stay and their numbers are hidden.

With an author chosen, the link **See them in the graph** opens the Graph tab of the same search.

### Finding somebody

Type into the field **Author or institution** and press **Find**. The lists then show only the people and places of work that have your words, still among the documents of the search. Clear the field to see all again.

- Capital letters, accents and apostrophes inside a word do not matter.
- The small words *a, an, and, at, for, in, of, the* are ignored, unless you type nothing else.
- Whole words are looked for first. If nothing has them, words that begin as yours do are taken: `Osl` finds *Oslo*.
- A name is also found by its initials: `Lee AB` finds *Ann B Lee*.
- At most 200 characters. Longer text is refused: "That is too long for a name. Shorten it to 200 characters."

**A misspelt word is corrected.** If nothing has what you typed, the panel tries known words that are spelled alike and says which it took, for example: "Nothing is called “Ann Leee”. This is for “ann lee”." Up to three unknown words are corrected. With more than three, nothing is.

**Words of a place of work.** When your words fit an institution, the list *Institutions* has a line **With “…”**, such as *With “Oslo”*. It stands for every affiliation that has all of your words, however it is written.

### What an institution is

A source gives no list of institutions. It gives what each author wrote as an affiliation, such as "Institute of Knees, Oslo, Norway". So an institution here is every affiliation that has all the words you ask for.

- Affiliations that differ only in capitals, accents, marks, small words or the order of their words are one line, shown in the writing that most documents have.
- A short form finds more than a full one: `Knees` takes every affiliation with that word, a full official name only those that have all of its words.

### The numbers when many documents match

HTMseek lists at most 1,000 documents of a search. Up to that number the panel counts over the documents themselves, and every number is exact.

Where more than 1,000 match:

- **Authors are still counted.** The panel takes the counts that the memory has of each spelling, and asks up to five more questions to put spellings together. If that is not enough for everybody, it says "Not every name that was found has been counted. Type more of it." Somebody with more documents than those shown may then be missing: type the name after **Find**.
- **Institutions are not listed.** The panel says "Narrow to 1,000 documents or fewer to see where the authors work." A place of work that you type after **Find** is still offered as *With “…”*.
- A number may read **at least**, for example "at least 12". This is so when the search holds more documents than could be asked about, and with search by meaning, where the panel asks no further questions because each would ask a model again.

## The two filters

A choice in the panel is a filter like any other of HTMseek: it stands above the results, it is in the address, and the browser's Back button undoes it. How filters combine is in HTMseek's manual, the page *Search*.

| Filter | Above the results | In the address | What it finds |
|---|---|---|---|
| Authors | Authors: Ann B Lee | `f=facet.authors.Ann+B+Lee` | every document of that person, under any spelling of the name |
| Institution | Institution: oslo | `f=facet.institution.oslo` | every document with an affiliation that has all of the words |

- **Any spelling stands for the person.** An address with `f=facet.authors.A+Lee` finds the same documents as one with `f=facet.authors.Ann+B+Lee`, when the two are one person.
- **Two authors** chosen together find what both wrote.
- **A person can be chosen whatever the number of documents**, with one limit. Two chosen people of many spellings each make many combinations: two names of three spellings are nine. Beyond 100 combinations the filter no longer asks by the spellings. It takes the documents of the person as a list, which is cut at 1,000.
- **A name or words that nothing has** find nothing. The page says "Something this search narrows by is not known here, so nothing can match."
- **A place of work with more than 1,000 documents in the collection cannot be chosen in the panel.** It is left out, and the panel says how many are: "Left out, as a filter cannot hold them: 1 with more than 1,000 documents in this collection." An address that names such a place holds the first 1,000 of its documents only.
- **An affiliation longer than 500 characters cannot be a filter.** The panel says "Affiliations too long for an address, left out: 1. Find a word of them."

## One person, several spellings

Sources write one person in several ways: *Ann B Lee*, *A B Lee*, *A Lee*. The plugin takes two spellings for one person when all of this holds:

1. **The surname is the same.** The surname is the last word of the name. Capitals and accents do not matter.
2. **The given names fit.** Taken in their order, each given name of the one is the same as the other's or its initial, and the shorter name may leave out the last ones. *Ann B*, *A B*, *Ann* and *A* fit each other. *Ann* and *Alan* do not. A given name in front may be left out only when what remains is written out: *Beth Lee* fits *Ann Beth Lee*, *B Lee* does not.
3. **They share a co-author.** Some document of each names the same other person, who is recognised by surname and first initial.
4. **Only one fuller name fits.** If *A Lee* could be *Ann Lee* or *Alan Lee*, and shares a co-author with both, it stays a person of its own.

The person is shown under the longest spelling.

What follows from the rules:

- Two people whose names are written the same are one person here, whoever they write with. So are two whose spellings fit and who share a co-author. They cannot be told apart.
- One person whose spellings never share a co-author stays two. A spelling that only stands alone on its documents is joined to no other.
- A place of work does not join spellings. Only a co-author does.
- A name of one word, without a given name, is joined to nothing.
- Where more than 50 fuller names share a surname and a first initial, a short spelling among them stays as it is written. Comparing every one with every other would take too long.
- A document that names one person twice, under two spellings, counts once.

Spellings are worked out again whenever the collection changes, so a new document can join two names that were apart, or leave them apart.

## Authors in the drawer

The drawer of a document shows who wrote it. With this plugin each name is a link that narrows the search to that person's documents. Up to four names are all shown. Of more, the first three are, followed by *and*, and a button such as **5 others** that shows the rest.

This takes the place of HTMseek's own line of names in the drawer, which has no links.

## The chart Teams

In the **Distributions** tab, below HTMseek's own charts, is **Who keeps coming back?**. It shows who keeps writing together among the documents of the search.

- **A team** is a set of documents that share an author, directly or through another one: if two documents share Ann Lee, and one of them shares Tom Reed with a third, all three are one team.
- Only documents with a date count. A team is a row when it has **three documents or more**.
- A row is named after the surnames of its three most frequent authors.
- The line of a row runs from the team's first document to its last. Each dot is a document, at its date.

What you can do:

- **Click a dot** to open that document.
- **Click a line** to narrow the search to what the team wrote. The filter reads "Only 7 documents" above the results.
- Point at a line to see the team's name, how many authors it has, and whether a click narrows.
- **Table** shows the same as rows: Team, Documents, Authors, Most frequent authors (the six most frequent, each with its number). **Save** downloads the chart. Both belong to every chart of HTMseek.

Below the title the chart says, for example, "4 of the 31 share no author with another. The largest team, around Lee, Reed and Okafor, wrote 9."

Its limits, and what the chart says of them:

| Limit | What happens | What the chart says |
|---|---|---|
| A team of more than 100 documents, or whose document numbers together are longer than 500 characters | it cannot be clicked | "Too many documents to narrow to". Narrow the search first. |
| More than 1,000 documents match | only the first 1,000 are read | "Of the first 1,000 only: narrow the search to see the teams of all." |
| A document with more than 50 authors | only its first 50 authors are counted | "Of those with very many authors (2), only the first 50 authors are counted." |
| No team of three | no rows | "No three of these are linked by a shared author. 12 of 12 share none with any other." |
| No document of the search has a date | no rows | "Nothing here names its authors and a date." |

## In the Graph tab

The Graph tab draws what two or more documents of a search share. With this plugin that includes their authors. A person with several spellings is one mark, under the spelling that most of the drawn documents have, or the first by the alphabet among equals. That need not be the longest spelling, which the panel shows. A click on it narrows the search to all documents of that person. The number beside it is what the click leaves.

## Who may see it, and refusals

The panel and the chart are answered at two addresses of the collection, `/c/<collection>/api/x/authors/people` and `/c/<collection>/api/x/authors/teams`. You do not open them yourself; the pages do.

- In a public collection they answer without an account. In a private collection a visitor gets nothing, as for the rest of that collection.
- For a visitor each answer counts as one step of the search, against the same allowance as the rest of Search. When it is used up, the panel shows "That was a lot at once. Try again in a while, or sign in." The allowance is a setting of HTMseek; see its manual, the page *Settings and models*.
- A search can have at most 20 filters. With 20 chosen, the panel may need one more to count and then shows "A search can have at most 20 filters."
- When something else fails, the panel shows the message in the place of the lists, and asks again at the next change of the search.

Other things the panel may say:

| The panel says | Why | What to do |
|---|---|---|
| None of these documents says who wrote it. | no document of the search names an author | look in another search, or check what the source gives |
| None of these documents has an author or institution called “…”. | your words fit nobody among the documents of the search | take a filter away, or try fewer words |
| Not all of these documents are listed, so where the authors work is not counted. | the search could not list all of its documents | narrow the search |
| With search by meaning, what you typed is not counted as a place of work. | more than 1,000 match, and counting would ask a model again | narrow the search, or search by words alone |

## Without the plugin

To run HTMseek without it:

```sh
HTMSEEK_PLUGINS=plugins:-authors
```

- The panel People, the two filters, the chart Teams and the authors in the Graph tab are gone.
- The drawer shows HTMseek's own line of names, without links.
- The PubMed plugin's enricher *Affiliations* does not run.
- No document changes. The plugin has no tables. The names and places of work are kept by HTMseek with each document, so everything is back when the plugin is loaded again.

What happens to documents when their source is removed is in HTMseek's manual, the page *Sources*. This plugin counts the documents that a search can find: one that was forgotten is counted for nobody, and no filter finds it.

What holds for every plugin that is left out is in HTMseek's manual, the page *Plugins*.

## Known gaps

- **Four hints are plain browser tooltips.** HTMseek's own tooltips keep clear of the mouse pointer; these four do not, so a large pointer can cover them. They are: "Documents by …" at a name in the drawer; the full name at each line of the panel, which helps where a long one is cut short; the full name at a person who cannot be chosen, a list that the panel does not fill at present; and "Too many documents to narrow to" at such a team in the table of the chart. This is point 3 of issue 113 of MadBomber/htmseek. The marks of the chart have HTMseek's own tooltips.
- **Two people with one name** who share a co-author are one person, and nothing on the pages lets you part them.
- **One person under two unrelated spellings**, such as a new surname, stays two, and nothing lets you join them.
- **No list of institutions.** A place of work is a matter of words; the same institution written in another language is another one.
- **A place of work with more than 1,000 documents** cannot be chosen in the panel.
- **Institutions are not listed where more than 1,000 documents match**, and the chart reads the first 1,000 only.
- **No settings of its own.** The numbers of this manual (100 lines after More, 3 documents for a team, 50 authors, 50 names alike, 5 questions) cannot be changed.
- **No page of a person.** There is no profile of an author, and no list of all authors of a collection beyond the panel.
