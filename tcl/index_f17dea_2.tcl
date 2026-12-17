# abstraction-provenance: {"artifact_sha256": "1c03bd9c43819bf5263494315774e1d067ae442eba0e635381db7cf5ac37a05f", "source_sha256": "f17deae3e31b89fd76d250bd20903b36591af417c97b34d987e923632be9ac37", "target_language": "tcl"}
# index.html — portiert nach tcl
# Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/raku/index.html
# auch in: OpenClaw@gateway2:skills/scripting-utils/references/raku/index.html
# Erzeugt: 2026-12-17 durch ABSTRACTIONS_MANAGER.py

Wait — I need to check the original again: "Search composite pages (Alt-C)" — original: `<label class="centreToggle" title="Search composite pages (Alt-C)" style="--switch-width: 10.5">`. Yes.
               - span text: Composite, on yes, off no
             - p: "Search in the names of composite pages, which combine similar information from the main web pages (Alt-C)"
             - label centreToggle title "Search primary sources (Alt-P)":
               - input id options-search-primary checkbox
               - span text: Primary, on yes, off no
             - p: "Search through the names of the main web pages (Alt-P)"
             - label centreToggle title "Open in new tab (Alt-Q)":
               - input id options-search-newtab checkbox
               - span text: "New tab", on yes, off no
             - p: "Once a search candidate has been chosen, it can be opened in a new tab or in the current tab (Alt-Q)"
             - p: "If all else fails, an item is added to use the Google search engine on the whole site"
             - button class `button is-warning` id options-search-reset-defaults: "Clear options, reset to defaults"
             - p: "Exit this page by pressing <Escape>, or clicking on X or on the background." — original: `Exit this page by pressing &lt;Escape&gt;, or clicking on X or on the background.` So text with escaped entities: `&lt;Escape&gt;`. I need to preserve `&lt;Escape&gt;` in output. So my text nodes must allow raw HTML entities. I'll have text nodes emitted as-is (no escaping), and use a separate proc for escaped text if needed. Since I control all content, I'll just include `&lt;Escape&gt;` literally in the text. But then my "text" proc shouldn't escape. OK: text nodes are raw; I write entities manually where needed. Also `&amp;` in "Getting started, Migration guides from other languages, &amp; Tutorials".
         - button class `modal-close is-large` aria-label close
       - div id download-ebook class modal:
         - div modal-background
         - div modal-content:
           - div box:
             - p: `<a href="/RakuDocumentation.epub" download>RakuDocumentation.epub</a> is a work in progress e-book. It targets the <a href="https://www.w3.org/publishing/epub3/">EPUB v3 specification</a>. It needs testing on a variety of ereaders (some of which may still implicitly expect compliance with EPUB v2). The CSS definitely needs enhancing (especially for code snippets). The Ebook opens in a Calibre reader, which is available on all operating systems.`
             - p: "Suggestions are welcome and should be addressed by opening an issue on the Raku/doc-website repository"
             - p: "Exit this popup by pressing &lt;Escape&gt;, or clicking on X or on the background."
         - button modal-close is-large aria-label close
   - div id wrapper:
     - section class `hero is-medium is-primary`:
       - div hero-body:
         - div container:
           - h1 class `title is-1 is-size-2-mobile has-text-centered`: "Raku documentation"
           - h2 class `subtitle is-4 has-text-centered mt-3`: "Welcome to the official documentation of the Raku<sup>®</sup> programming language!"
     - section class section:
       - div class `container px-4`:
         - div class `columns is-multiline`:
           - comment "Card"
           - card columns (6 cards + 2 svg cards):
             Card 1: div class `column is-one-half` > div class `card card-home` > div card-content:
               - div has-text-centered: a href /introduction > span class `icon is-large has-text-primary` > i class `fas fa-graduation-cap icon-large`
               - div class `content has-text-centered`: p class `title is-5 has-text-primary` > a href /introduction: "Getting started, Migration guides from other languages, &amp; Tutorials"
               - div class `content has-text-centered`: "Documents introducing the language for various audiences."
               - div has-text-centered: a class `button is-primary` href /introduction > strong: "Learn more"
             Card 2: column is-one-half, card: a href /reference, icon `fas fa-book icon-large`, title link "Language References", text "Documents explaining the various conceptual parts of the language.", button /reference.
             Card 3: column is
