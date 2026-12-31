# Changelog

## 0.1.0 (not released)

- The authors plugin of HTMseek as a gem of its own. Until now it was the folder `plugins/authors` of the application; its history is kept here.
- What it does is unchanged: people by name, institution or words, the two filters, the panel *People*, the list *Authors* of a document and the chart *Teams*.
- `Htmseek::Authors::VERSION`.
- `test/names_test.rb`: the plugin and its tests name nothing of the application that is not public.
- Its own tests load the application and need neither its database nor a browser. Six tests that need one or the other moved to the application (`test/plugins/installed/authors`): the two endpoints, the marks of the chart, the people of the Graph tab, two collections side by side, and the pages in a real browser.
- The tests of the scripts are told where the application is (`HTMSEEK_ROOT`), whose file for plugins the scripts import.
- `docs/manual.md`: what the plugin adds to HTMseek, for those who use it. It is in the package.
