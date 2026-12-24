// abstraction-provenance: {"artifact_sha256": "9fc02b8d55c33b01aaf65d1c082bb0f57e54e3ba5c0f428b021adf1155309fa5", "source_sha256": "f17deae3e31b89fd76d250bd20903b36591af417c97b34d987e923632be9ac37", "target_language": "c"}
// index.html — portiert nach c
// Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/raku/index.html
// auch in: OpenClaw@gateway2:skills/scripting-utils/references/raku/index.html
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>

#define W(s) fputs((s), out)

static void write_search_option(FILE *out, const char *id, const char *title,
                                const char *label, const char *on,
                                const char *off, const char *description)
{
    fprintf(out,
        "<label class=\"centreToggle\" title=\"%s\" style=\"--switch-width: 10.5\">"
        "<input id=\"options-search-%s\" type=\"checkbox\">"
        "<span class=\"text\">%s</span><span class=\"on\">%s</span>"
        "<span class=\"off\">%s</span></label><p>%s</p>\n",
        title, id, label, on, off, description);
}

static void write_card(FILE *out, const char *column_class, const char *href,
                       const char *icon, const char *title, const char *description)
{
    fprintf(out,
        "<div class=\"column %s\"><div class=\"card card-home\">"
        "<div class=\"card-content\"><div class=\"has-text-centered\">"
        "<a href=\"%s\"><span class=\"icon is-large has-text-primary\">"
        "<i class=\"fas %s icon-large\"></i></span></a></div>"
        "<div class=\"content has-text-centered\"><p class=\"title is-5 has-text-primary\">"
        "<a href=\"%s\">%s</a></p></div>"
        "<div class=\"content has-text-centered\">%s</div>"
        "<div class=\"has-text-centered\"><a class=\"button is-primary\" href=\"%s\">"
        "<strong>Learn more</strong></a></div></div></div></div>\n",
        column_class, href, icon, href, title, description, href);
}

static void write_list(FILE *out, const char *title,
                       const char *const items[][2], size_t count)
{
    fprintf(out, "<div class=\"column\"><p class=\"head\">%s</p><ul>\n", title);
    for (size_t i = 0; i < count; ++i)
        fprintf(out, "<li><a href=\"%s\">%s</a></li>\n", items[i][0], items[i][1]);
    W("</ul></div>\n");
}

int main(int argc, char **argv)
{
    if (argc != 2) {
        fprintf(stderr, "Usage: %s output-file\n", argv[0]);
        return EXIT_FAILURE;
    }

    FILE *out = fopen(argv[1], "wb");
    if (!out) {
        perror(argv[1]);
        return EXIT_FAILURE;
    }

    static const char *const stylesheets[] = {
        "/assets/css/Website.css",
        "/assets/css/css/filtered-toc-dark.css|dark",
        "/assets/css/css/filtered-toc-light.css|light",
        "/assets/css/css/rainbow-dark.css|dark",
        "/assets/css/css/rainbow-light.css|light",
        "/assets/css/tm-styling.css",
        "/assets/css/tm-light.css|light",
        "/assets/css/tm-dark.css|dark",
        "/assets/css/all.min.css",
        "/assets/css/listf-styling-light.css|light",
        "/assets/css/listf-styling-dark.css|dark",
        "/assets/css/typegraph-styling.css",
        "/assets/css/typegraph-dark.css|dark",
        "/assets/css/typegraph-light.css|light",
        "/assets/css/css/page-styling-main.css",
        "/assets/css/css/page-styling-dark.css|dark",
        "/assets/css/css/page-styling-light.css|light",
        "/assets/css/css/chyronToggle-dark.css|dark",
        "/assets/css/css/chyronToggle-light.css|light",
        "/assets/css/css/centreToggle-dark.css|dark",
        "/assets/css/css/centreToggle-light.css|light",
        "/assets/css/css/options-search-light.css|light",
        "/assets/css/css/options-search-dark.css|dark",
        "https://cdnjs.cloudflare.com/ajax/libs/highlight.js/11.9.0/styles/atom-one-light.min.css|light",
        "https://cdnjs.cloudflare.com/ajax/libs/highlight.js/11.9.0/styles/atom-one-dark.min.css|dark",
        "https://cdn.jsdelivr.net/npm/@tarekraafat/autocomplete.js@10.2.7/dist/css/autoComplete.min.css"
    };
    static const char *const scripts[] = {
        "https://ajax.googleapis.com/ajax/libs/jquery/3.6.0/jquery.min.js",
        "/assets/scripts/all.min.js",
        "/assets/scripts/tableManager.js",
        "/assets/scripts/filter-script.js",
        "https://cdn.jsdelivr.net/npm/fuzzysort@2.0.4/fuzzysort.min.js",
        "https://cdn.jsdelivr.net/npm/@tarekraafat/autocomplete.js@10.2.7/dist/autoComplete.min.js",
        "/assets/scripts/filtered-toc.js",
        "https://cdnjs.cloudflare.com/ajax/libs/highlight.js/11.9.0/highlight.min.js",
        "https://cdnjs.cloudflare.com/ajax/libs/highlight.js/11.9.0/languages/haskell.min.js",
        "/assets/scripts/options-search.js",
        "/assets/scripts/page-styling.js",
        "/assets/scripts/rainbow.js"
    };

    W("<!DOCTYPE html>\n<html lang=\"en\" class=\"fontawesome-i2svg-active fontawesome-i2svg-complete\" style=\"scroll-padding-top:60px\">\n<head>\n");
    W("<title>Raku Documentation | Raku Documentation</title>\n<meta charset=\"UTF-8\" />\n");
    W("<link href=\"/assets/images/Camelia.ico\" rel=\"icon\" type=\"image/x-icon\"/>\n");
    for (size_t i = 0; i < sizeof(stylesheets) / sizeof(stylesheets[0]); ++i) {
        const char *entry = stylesheets[i];
        const char *separator = NULL;
        for (const char *p = entry; *p; ++p)
            if (*p == '|') separator = p;
        if (separator) {
            fprintf(out, "<link rel=\"stylesheet\" href=\"%.*s\" title=\"%s\" />\n",
                    (int)(separator - entry), entry, separator + 1);
        } else {
            fprintf(out, "<link rel=\"stylesheet\" href=\"%s\" />\n", entry);
        }
    }
    for (size_t i = 0; i < sizeof(scripts) / sizeof(scripts[0]); ++i)
        fprintf(out, "<script src=\"%s\"></script>\n", scripts[i]);
    W("</head>\n<body class=\"has-navbar-fixed-top\">\n");
    W("<div id=\"Raku_Documentation\" class=\"top-of-page\"></div>\n");
    W("<nav class=\"navbar is-fixed-top is-flex-touch\" role=\"navigation\" aria-label=\"main navigation\">\n");
    W("<div class=\"container is-justify-content-space-around\"><div class=\"navbar-brand\">");
    W("<div class=\"navbar-logo\"><a class=\"navbar-item\" href=\"/\"><img src=\"/assets/images/camelia-recoloured.png\" alt=\"Raku\" width=\"52.83\" height=\"38\"></a><span class=\"navbar-logo-tm\">tm</span></div>");
    W("<a role=\"button\" class=\"navbar-burger burger\" aria-label=\"menu\" aria-expanded=\"false\" data-target=\"navMenu\"><span aria-hidden=\"true\"></span><span aria-hidden=\"true\"></span><span aria-hidden=\"true\"></span></a>");
    W("</div><div id=\"navMenu\" class=\"navbar-menu\"><div class=\"navbar-start\">\n");
    W("<a class=\"navbar-item\" href=\"/introduction\" title=\"Getting started, Tutorials, Migration guides\">Introduction</a>\n");
    W("<a class=\"navbar-item\" href=\"/reference\" title=\"Fundamentals, General reference\">Reference</a>\n");
    W("<a class=\"navbar-item\" href=\"/miscellaneous\" title=\"Programs, Experimental\">Miscellaneous</a>\n");
    W("<a class=\"navbar-item\" href=\"/types\" title=\"The core types (classes) available\">Types</a>\n");
    W("<a class=\"navbar-item\" href=\"/routines\" title=\"Searchable table of routines\">Routines</a>\n");
    W("<a class=\"navbar-item\" href=\"https://raku.org\" title=\"Home page for community\">Raku<sup>®</sup></a>\n");
    W("<a class=\"navbar-item\" href=\"https://web.libera.chat/#raku\" title=\"IRC live chat\">Chat</a>\n");
    W("<div class=\"navbar-item has-dropdown is-hoverable\"><a class=\"navbar-link\">More</a><div class=\"navbar-dropdown is-right is-rounded\">\n");
    W("<hr class=\"navbar-divider\"><a class=\"navbar-item js-modal-trigger\" data-target=\"download-ebook\">Download E-Book (epub)</a>\n");
    W("<hr class=\"navbar-divider\"><a class=\"navbar-item\" href=\"/about\">About</a>\n");
    W("<hr class=\"navbar-divider\"><a class=\"navbar-item has-text-red\" href=\"https://github.com/raku/doc-website/issues\">Report an issue with this site</a>\n");
    W("<hr class=\"navbar-divider\"><a class=\"navbar-item\" href=\"https://github.com/raku/doc/issues\">Report an issue with the documentation content</a>\n");
    W("</div></div></div>\n");
    W("<div class=\"navbar-end navbar-search-wrapper\"><div class=\"navbar-item\"><div class=\"field has-addons\"><div class=\"autoComplete_options\">");
    W("<input class=\"control input\" id=\"autoComplete\" type=\"search\" dir=\"ltr\" spellcheck=\"false\" autocorrect=\"off\" autocomplete=\"off\" autocapitalize=\"off\" placeholder=\"🔍 Type f to search for ...\">");
    W("</div><div class=\"control\" title=\"Search options\"><a class=\"button is-primary js-modal-trigger\" data-target=\"options-search-info\"><span class=\"icon\"><i class=\"fas fa-cogs\"></i></span></a></div></div></div></div>\n");

    W("<div id=\"options-search-info\" class=\"modal\"><div class=\"modal-background\"></div><div class=\"modal-content\"><div class=\"box\">");
    W("<p>The last search was: <span id=\"selected-candidate\" class=\"ss-selected\"></span></p><div class=\"control is-grouped is-grouped-centered options-search-controls\">\n");
    write_search_option(out, "extra", "Include extra information (Alt-E)", "Extra info", "yes", "no",
                        "The search response can be shortened by excluding the extra information line (Alt-E)");
    write_search_option(out, "loose", "Search engine type Strict/Loose (Alt-L)", "Search type", "loose", "strict",
                        "The search engine can perform a strict search (only the characters in the search box) or a loose search (Alt-L)");
    write_search_option(out, "headings", "Search in headings (Alt-H)", "Headings", "yes", "no",
                        "Search through headings in all web-pages (Alt-H)");
    write_search_option(out, "indexed", "Search indexed items (Alt-I)", "Indexed", "yes", "no",
                        "Search through all indexed items (Alt-I)");
    write_search_option(out, "composite", "Search composite pages (Alt-C)", "Composite", "yes", "no",
                        "Search in the names of composite pages, which combine similar information from the main web pages (Alt-C)");
    write_search_option(out, "primary", "Search primary sources (Alt-P)", "Primary", "yes", "no",
                        "Search through the names of the main web pages (Alt-P)");
    write_search_option(out, "newtab", "Open in new tab (Alt-Q)", "New tab", "yes", "no",
                        "Once a search candidate has been chosen, it can be opened in a new tab or in the current tab (Alt-Q)");
    W("<p>If all else fails, an item is added to use the Google search engine on the whole site</p>");
    W("<button class=\"button is-warning\" id=\"options-search-reset-defaults\">Clear options, reset to defaults</button>");
    W("<p>Exit this page by pressing &lt;Escape&gt;, or clicking on X or on the background.</p>");
    W("</div></div></div><button class=\"modal-close is-large\" aria-label=\"close\"></button></div>\n");

    W("</div><div id=\"download-ebook\" class=\"modal\"><div class=\"modal-background\"></div><div class=\"modal-content\"><div class=\"box\">");
    W("<p><a href=\"/RakuDocumentation.epub\" download>RakuDocumentation.epub</a> is a work in progress e-book. It targets the <a href=\"https://www.w3.org/publishing/epub3/\">EPUB v3 specification</a>. It needs testing on a variety of ereaders (some of which may still implicitly expect compliance with EPUB v2). The CSS definitely needs enhancing (especially for code snippets). The Ebook opens in a Calibre reader, which is available on all operating systems.</p>");
    W("<p>Suggestions are welcome and should be addressed by opening an issue on the Raku/doc-website repository</p>");
    W("<p>Exit this popup by pressing &lt;Escape&gt;, or clicking on X or on the background.</p>");
    W("</div></div><button class=\"modal-close is-large\" aria-label=\"close\"></button></div>\n");
    W("</div></nav>\n");

    W("<div id=\"wrapper\"><section class=\"hero is-medium is-primary\"><div class=\"hero-body\"><div class=\"container\">");
    W("<h1 class=\"title is-1 is-size-2-mobile has-text-centered\">Raku documentation</h1>");
    W("<h2 class=\"subtitle is-4 has-text-centered mt-3\">Welcome to the official documentation of the Raku<sup>®</sup> programming language!</h2>");
    W("</div></div></section><section class=\"section\"><div class=\"container px-4\"><div class=\"columns is-multiline\">\n");

    write_card(out, "is-one-half", "/introduction", "fa-graduation-cap",
               "Getting started, Migration guides from other languages, &amp; Tutorials",
               "Documents introducing the language for various audiences.");
    write_card(out, "is-one-half", "/reference", "fa-book", "Language References",
               "Documents explaining the various conceptual parts of the language.");
    write_card(out, "is-one-third", "/types", "fa-layer-group", "Type Reference",
               "Index of built-in classes, roles and enums.");
    write_card(out, "is-one-third", "/routines", "fa-paperclip", "Routine Reference",
               "Index of built-in subroutines and methods.");
    write_card(out, "is-one-third", "/miscellaneous", "fa-code", "Miscellaneous",
               "Documents explaining experimental topics and Raku programs rather than the language itself.");
    write_card(out, "is-one-half", "/language/faq", "fa-question-circle",
               "FAQs (Frequently Asked Questions)",
               "A collection of questions that have cropped up often, along with answers.");
    write_card(out, "is-one-half", "/language/community", "fa-user-friends", "Community",
               "Information about the Raku development community, email lists, IRC and IRC bots, and blogs.");

    W("</div></div></section><div class=\"raku links-block\"><div class=\"container px-4 py-5\"><div class=\"columns is-vcentered\">");
    W("<div class=\"column is-one-third has-text-centered\"><div class=\"pt-5\"><span class=\"icon is-large\"><i class=\"fas fa-hashtag icon-large\"></i></span></div></div>");
    W("<div class=\"column is-two-thirds\"><div class=\"columns px-4\">\n");

    static const char *const community[][2] = {
        {"https://www.reddit.com/r/rakulang/", "Reddit"},
        {"https://fosstodon.org/@rakulang", "Mastodon"},
        {"https://www.facebook.com/groups/1595443877388632/", "Facebook"},
        {"https://stackoverflow.com/questions/tagged/raku", "Stack Overflow"}
    };
    static const char *const resources[][2] = {
        {"https://raku.guide/", "The Raku Guide"},
        {"https://perl6book.com/", "Books"},
        {"https://www.raku.org/community/rosettacode", "Rosetta Code"}
    };
    static const char *const explore[][2] = {
        {"https://planet.raku.org/", "Raku Blog Aggregator"},
        {"https://rakudoweekly.blog/", "Rakudo Weekly"},
        {"https://perlweeklychallenge.org/", "The Weekly Challenge"},
        {"https://raku-advent.blog/", "Raku Advent Calendar"}
    };
    write_list(out, "Community", community, sizeof(community) / sizeof(community[0]));
    write_list(out, "Resources", resources, sizeof(resources) / sizeof(resources[0]));
    write_list(out, "Explore", explore, sizeof(explore) / sizeof(explore[0]));

    W("</div></div></div></div></div></div></div>\n");
    W("<footer class=\"footer main-footer\"><div class=\"container px-4\"><nav class=\"level\"><div class=\"level-left\">");
    W("<div class=\"level-item\"><a href=\"/about\">About</a></div>");
    W("<div class=\"level-item\"><a id=\"toggle-theme\">Toggle theme</a></div>");
    W("<div class=\"level-item\" title=\"0ead45c 2026-04-04\"><a>Commit</a></div>");
    W("</div><div class=\"level-right\"><div class=\"level-item\"><a href=\"/license\">License</a></div></div>");
    W("</nav></div></footer>\n</body>\n</html>\n");

    if (fclose(out) != 0) {
        perror(argv[1]);
        return EXIT_FAILURE;
    }
    return EXIT_SUCCESS;
}
