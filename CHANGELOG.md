# Changelog

## Unreleased

- The four hints that were `title` attributes are HTMseek's tooltips now (`tipped` of `/js/plugin.js`): they keep clear of a large mouse pointer, and the keyboard shows them too. It needs an HTMseek that gives plugins `tipped`; with an older one the scripts do not load.
- After a search that failed, the People panel no longer stays dimmed. It needs an HTMseek that says so (`context.failed`); with an older one it is as before.
- The name that narrowed by the keyboard keeps the focus when the panel is drawn anew.
- `test/installed/`: the tests of HTMseek with this plugin installed, which were in HTMseek (`test/plugins/installed/authors`). They are skipped when the plugin is tested on its own.

## 0.4.0 (not released)

- The number follows HTMseek's: a plugin has the first two numbers of the HTMseek it is made for, 0.4, which HTMseek has from the htm gem that it is built on. HTMseek does not start with a plugin of another 0.x. The third number is the plugin's own. There was no 0.1.0 to 0.3.x of this gem.
- The authors plugin of HTMseek as a gem of its own. Until now it was the folder `plugins/authors` of the application; its history is kept here.
- What it does is unchanged: people by name, institution or words, the two filters, the panel *People*, the list *Authors* of a document and the chart *Teams*.
- `Htmseek::Authors::VERSION`.
- `test/names_test.rb`: the plugin and its tests name nothing of the application that is not public.
- Its own tests load the application and need neither its database nor a browser. Six tests that need one or the other moved to the application (`test/plugins/installed/authors`): the two endpoints, the marks of the chart, the people of the Graph tab, two collections side by side, and the pages in a real browser.
- The tests of the scripts are told where the application is (`HTMSEEK_ROOT`), whose file for plugins the scripts import.
- `docs/manual.md`: what the plugin adds to HTMseek, for those who use it. It is in the package.
