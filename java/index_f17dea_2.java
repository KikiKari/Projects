// abstraction-provenance: {"artifact_sha256": "8213e2b661a0dcffbc6d3a6dd5bc30e13411a6a7b166bfcdfc2f05bf16f738b1", "source_sha256": "f17deae3e31b89fd76d250bd20903b36591af417c97b34d987e923632be9ac37", "target_language": "java"}
// index.html — portiert nach java
// Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/raku/index.html
// auch in: OpenClaw@gateway2:skills/scripting-utils/references/raku/index.html
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

import java.io.FileOutputStream;
import java.nio.file.Path;
import javax.xml.parsers.DocumentBuilderFactory;
import javax.xml.transform.OutputKeys;
import javax.xml.transform.Transformer;
import javax.xml.transform.TransformerFactory;
import javax.xml.transform.dom.DOMSource;
import javax.xml.transform.stream.StreamResult;
import org.w3c.dom.Document;
import org.w3c.dom.Element;
import org.w3c.dom.Node;

public class IndexHtmlGenerator {
    private static Document document;

    private static Element el(Node parent, String tag, String... attributes) {
        Element element = document.createElement(tag);
        for (int i = 0; i < attributes.length; i += 2) {
            element.setAttribute(attributes[i], attributes[i + 1]);
        }
        parent.appendChild(element);
        return element;
    }

    private static Element txt(Node parent, String tag, String value, String... attributes) {
        Element element = el(parent, tag, attributes);
        element.appendChild(document.createTextNode(value));
        return element;
    }

    private static void text(Node parent, String value) {
        parent.appendChild(document.createTextNode(value));
    }

    private static void link(Element parent, String href, String label, String... attributes) {
        String[] attrs = new String[attributes.length + 2];
        attrs[0] = "href";
        attrs[1] = href;
        System.arraycopy(attributes, 0, attrs, 2, attributes.length);
        txt(parent, "a", label, attrs);
    }

    private static void svgPath(Element parent, String viewBox, String pathData, String classes, String icon) {
        Element svg = el(parent, "svg",
                "class", "svg-inline--fa " + classes + " icon-large",
                "aria-hidden", "true",
                "data-prefix", "fas",
                "data-icon", icon,
                "role", "img",
                "xmlns", "http://www.w3.org/2000/svg",
                "viewBox", viewBox,
                "data-fa-i2svg", "");
        el(svg, "path", "fill", "currentColor", "d", pathData);
    }

    private static void buildHead(Element html) {
        Element head = el(html, "head");
        txt(head, "title", "Raku Documentation | Raku Documentation");
        el(head, "meta", "charset", "UTF-8");
        el(head, "link", "href", "/assets/images/Camelia.ico", "rel", "icon", "type", "image/x-icon");

        String[][] styles = {
                {"/assets/css/Website.css", ""},
                {"/assets/css/css/filtered-toc-dark.css", "dark"},
                {"/assets/css/css/filtered-toc-light.css", "light"},
                {"/assets/css/css/rainbow-dark.css", "dark"},
                {"/assets/css/css/rainbow-light.css", "light"},
                {"/assets/css/tm-styling.css", ""},
                {"/assets/css/tm-light.css", "light"},
                {"/assets/css/tm-dark.css", "dark"},
                {"/assets/css/all.min.css", ""},
                {"/assets/css/listf-styling-light.css", "light"},
                {"/assets/css/listf-styling-dark.css", "dark"},
                {"/assets/css/typegraph-styling.css", ""},
                {"/assets/css/typegraph-dark.css", "dark"},
                {"/assets/css/typegraph-light.css", "light"},
                {"/assets/css/css/page-styling-main.css", ""},
                {"/assets/css/css/page-styling-dark.css", "dark"},
                {"/assets/css/css/page-styling-light.css", "light"},
                {"/assets/css/css/chyronToggle-dark.css", "dark"},
                {"/assets/css/css/chyronToggle-light.css", "light"},
                {"/assets/css/css/centreToggle-dark.css", "dark"},
                {"/assets/css/css/centreToggle-light.css", "light"},
                {"/assets/css/css/options-search-light.css", "light"},
                {"/assets/css/css/options-search-dark.css", "dark"},
                {"https://cdnjs.cloudflare.com/ajax/libs/highlight.js/11.9.0/styles/atom-one-light.min.css", "light"},
                {"https://cdnjs.cloudflare.com/ajax/libs/highlight.js/11.9.0/styles/atom-one-dark.min.css", "dark"},
                {"https://cdn.jsdelivr.net/npm/@tarekraafat/autocomplete.js@10.2.7/dist/css/autoComplete.min.css", ""}
        };
        for (String[] style : styles) {
            if (style[1].isEmpty()) {
                el(head, "link", "rel", "stylesheet", "href", style[0]);
            } else {
                el(head, "link", "rel", "stylesheet", "href", style[0], "title", style[1]);
            }
        }

        String[] scripts = {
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
        for (String script : scripts) {
            el(head, "script", "src", script);
        }
    }

    private static void buildSearchOptions(Element parent) {
        Element modal = el(parent, "div", "id", "options-search-info", "class", "modal");
        el(modal, "div", "class", "modal-background");
        Element modalContent = el(modal, "div", "class", "modal-content");
        Element box = el(modalContent, "div", "class", "box");

        Element p = el(box, "p");
        text(p, "The last search was: ");
        el(p, "span", "id", "selected-candidate", "class", "ss-selected");

        Element controls = el(box, "div", "class", "control is-grouped is-grouped-centered options-search-controls");
        addSearchToggle(controls, "options-search-extra", "Include extra information (Alt-E)", "Extra info", "yes", "no");
        txt(controls, "p", "The search response can be shortened by excluding the extra information line (Alt-E)");

        addSearchToggle(controls, "options-search-loose", "Search engine type Strict/Loose (Alt-L)", "Search type", "loose", "strict");
        txt(controls, "p", " The search engine can perform a strict search (only the characters in the search box) or a loose search (Alt-L)");

        addSearchToggle(controls, "options-search-headings", "Search in headings (Alt-H)", "Headings", "yes", "no");
        txt(controls, "p", "Search through headings in all web-pages (Alt-H)");

        addSearchToggle(controls, "options-search-indexed", "Search indexed items (Alt-I)", "Indexed", "yes", "no");
        txt(controls, "p", "Search through all indexed items (Alt-I)");

        addSearchToggle(controls, "options-search-composite", "Search composite pages (Alt-C)", "Composite", "yes", "no");
        txt(controls, "p", "Search in the names of composite pages, which combine similar information from the main web pages (Alt-C)");

        addSearchToggle(controls, "options-search-primary", "Search primary sources (Alt-P)", "Primary", "yes", "no");
        txt(controls, "p", "Search through the names of the main web pages (Alt-P)");

        addSearchToggle(controls, "options-search-newtab", "Open in new tab (Alt-Q)", "New tab", "yes", "no");
        txt(controls, "p", "Once a search candidate has been chosen, it can be opened in a new tab or in the current tab (Alt-Q)");
        txt(controls, "p", "If all else fails, an item is added to use the Google search engine on the whole site");
        txt(controls, "button", "Clear options, reset to defaults",
                "class", "button is-warning", "id", "options-search-reset-defaults");
        txt(controls, "p", "Exit this page by pressing <Escape>, or clicking on X or on the background.");
        el(modal, "button", "class", "modal-close is-large", "aria-label", "close");
    }

    private static void addSearchToggle(Element parent, String id, String title, String label, String on, String off) {
        Element toggle = el(parent, "label", "class", "centreToggle", "title", title, "style", "--switch-width: 10.5");
        el(toggle, "input", "id", id, "type", "checkbox");
        txt(toggle, "span", label, "class", "text");
        txt(toggle, "span", on, "class", "on");
        txt(toggle, "span", off, "class", "off");
    }

    private static void buildEbookModal(Element parent) {
        Element modal = el(parent, "div", "id", "download-ebook", "class", "modal");
        el(modal, "div", "class", "modal-background");
        Element content = el(modal, "div", "class", "modal-content");
        Element box = el(content, "div", "class", "box");

        Element p1 = el(box, "p");
        link(p1, "/RakuDocumentation.epub", "RakuDocumentation.epub", "download", "");
        text(p1, " is a work in progress e-book. It targets the ");
        link(p1, "https://www.w3.org/publishing/epub3/", "EPUB v3 specification");
        text(p1, ". It needs testing on a variety of ereaders (some of which may still implicitly expect compliance with EPUB v2). The CSS definitely needs enhancing (especially for code snippets). The Ebook opens in a Calibre reader, which is available on all operating systems.");

        Element p2 = el(box, "p");
        text(p2, "Suggestions are welcome and should be addressed by opening an issue on the Raku/doc-website repository");

        txt(box, "p", "Exit this popup by pressing <Escape>, or clicking on X or on the background.");
        el(modal, "button", "class", "modal-close is-large", "aria-label", "close");
    }

    private static void buildNavbar(Element body) {
        el(body, "div", "id", "Raku_Documentation", "class", "top-of-page");
        Element nav = el(body, "nav", "class", "navbar is-fixed-top is-flex-touch",
                "role", "navigation", "aria-label", "main navigation");
        Element container = el(nav, "div", "class", "container is-justify-content-space-around");
        Element brand = el(container, "div", "class", "navbar-brand");
        Element logo = el(brand, "div", "class", "navbar-logo");
        Element logoLink = el(logo, "a", "class", "navbar-item", "href", "/");
        el(logoLink, "img", "src", "/assets/images/camelia-recoloured.png",
                "alt", "Raku", "width", "52.83", "height", "38");
        txt(logo, "span", "tm", "class", "navbar-logo-tm");

        Element burger = el(brand, "a", "role", "button", "class", "navbar-burger burger",
                "aria-label", "menu", "aria-expanded", "false", "data-target", "navMenu");
        for (int i = 0; i < 3; i++) {
            el(burger, "span", "aria-hidden", "true");
        }

        Element menu = el(container, "div", "id", "navMenu", "class", "navbar-menu");
        Element start = el(menu, "div", "class", "navbar-start");
        link(start, "/introduction", "Introduction", "class", "navbar-item",
                "title", "Getting started, Tutorials, Migration guides");
        link(start, "/reference", "Reference", "class", "navbar-item",
                "title", "Fundamentals, General reference");
        link(start, "/miscellaneous", "Miscellaneous", "class", "navbar-item",
                "title", "Programs, Experimental");
        link(start, "/types", "Types", "class", "navbar-item",
                "title", "The core types (classes) available");
        link(start, "/routines", "Routines", "class", "navbar-item",
                "title", "Searchable table of routines");

        Element raku = el(start, "a", "class", "navbar-item", "href", "https://raku.org",
                "title", "Home page for community");
        text(raku, "Raku");
        txt(raku, "sup", "®");

        link(start, "https://web.libera.chat/#raku", "Chat", "class", "navbar-item", "title", "IRC live chat");

        Element more = el(start, "div", "class", "navbar-item has-dropdown is-hoverable");
        txt(more, "a", "More", "class", "navbar-link");
        Element dropdown = el(more, "div", "class", "navbar-dropdown is-right is-rounded");
        el(dropdown, "hr", "class", "navbar-divider");
        link(dropdown, "", "Download E-Book (epub)", "class", "navbar-item js-modal-trigger",
                "data-target", "download-ebook");
        el(dropdown, "hr", "class", "navbar-divider");
        link(dropdown, "/about", "About", "class", "navbar-item");
        el(dropdown, "hr", "class", "navbar-divider");
        link(dropdown, "https://github.com/raku/doc-website/issues",
                "Report an issue with this site", "class", "navbar-item has-text-red");
        el(dropdown, "hr", "class", "navbar-divider");
        link(dropdown, "https://github.com/raku/doc/issues",
                "Report an issue with the documentation content", "class", "navbar-item");

        Element searchWrapper = el(menu, "div", "class", "navbar-end navbar-search-wrapper");
        Element navbarItem = el(searchWrapper, "div", "class", "navbar-item");
        Element field = el(navbarItem, "div", "class", "field has-addons");
        Element autoComplete = el(field, "div", "class", "autoComplete_options");
        el(autoComplete, "input", "class", "control input", "id", "autoComplete",
                "type", "search", "dir", "ltr", "spellcheck", "false", "autocorrect", "off",
                "autocomplete", "off", "autocapitalize", "off",
                "placeholder", "🔍 Type f to search for ...");
        Element control = el(field, "div", "class", "control", "title", "Search options");
        Element optionsButton = el(control, "a", "class", "button is-primary js-modal-trigger",
                "data-target", "options-search-info");
        Element icon = el(optionsButton, "span", "class", "icon");
        el(icon, "i", "class", "fas fa-cogs");

        buildSearchOptions(menu);
        buildEbookModal(container);
    }

    private static void addCard(Element columns, String columnClass, String href, String title,
                                String description, String iconClass, String svgKind) {
        Element column = el(columns, "div", "class", columnClass);
        Element card = el(column, "div", "class", "card card-home");
        Element content = el(card, "div", "class", "card-content");
        Element centeredIcon = el(content, "div", "class", "has-text-centered");
        Element iconLink = el(centeredIcon, "a", "href", href);
        Element icon = el(iconLink, "span", "class", "icon is-large has-text-primary");

        if (svgKind == null) {
            el(icon, "i", "class", "fas " + iconClass + " icon-large");
        } else if (svgKind.equals("faq")) {
            svgPath(icon, "0 0 512 512",
                    "M504 256c0 136.997-111.043 248-248 248S8 392.997 8 256C8 119.083 119.043 8 256 8s248 111.083 248 248zM262.655 90c-54.497 0-89.255 22.957-116.549 63.758-3.536 5.286-2.353 12.415 2.715 16.258l34.699 26.31c5.205 3.947 12.621 3.008 16.665-2.122 17.864-22.658 30.113-35.797 57.303-35.797 20.429 0 45.698 13.148 45.698 32.958 0 14.976-12.363 22.667-32.534 33.976C247.128 238.528 216 254.941 216 296v4c0 6.627 5.373 12 12 12h56c6.627 0 12-5.373 12-12v-1.333c0-28.462 83.186-29.647 83.186-106.667 0-58.002-60.165-102-116.531-102zM256 338c-25.365 0-46 20.635-46 46 0 25.364 20.635 46 46 46s46-20.636 46-46c0-25.365-20.635-46-46-46z",
                    "fa-question-circle fa-w-16", "question-circle");
        } else {
            svgPath(icon, "0 0 640 512",
                    "M192 256c61.9 0 112-50.1 112-112S253.9 32 192 32 80 82.1 80 144s50.1 112 112 112zm76.8 32h-8.3c-20.8 10-43.9 16-68.5 16s-47.6-6-68.5-16h-8.3C51.6 288 0 339.6 0 403.2V432c0 26.5 21.5 48 48 48h288c26.5 0 48-21.5 48-48v-28.8c0-63.6-51.6-115.2-115.2-115.2zM480 256c53 0 96-43 96-96s-43-96-96-96-96 43-96 96 43 96 96 96zm48 32h-3.8c-13.9 4.8-28.6 8-44.2 8s-30.3-3.2-44.2-8H432c-20.4 0-39.2 5.9-55.7 15.4 24.4 26.3 39.7 61.2 39.7 99.8v38.4c0 2.2-.5 4.3-.6 6.4H592c26.5 0 48-21.5 48-48 0-61.9-50.1-112-112-112z",
                    "fa-user-friends fa-w-20", "user-friends");
        }

        Element titleContent = el(content, "div", "class", "content has-text-centered");
        Element titleParagraph = el(titleContent, "p", "class", "title is-5 has-text-primary");
        link(titleParagraph, href, title);

        txt(content, "div", description, "class", "content has-text-centered");
        Element learnMore = el(content, "div", "class", "has-text-centered");
        Element button = el(learnMore, "a", "class", "button is-primary", "href", href);
        txt(button, "strong", "Learn more");
    }

    private static void buildHome(Element body) {
        Element wrapper = el(body, "div", "id", "wrapper");
        Element hero = el(wrapper, "section", "class", "hero is-medium is-primary");
        Element heroBody = el(hero, "div", "class", "hero-body");
        Element heroContainer = el(heroBody, "div", "class", "container");
        txt(heroContainer, "h1", "Raku documentation",
                "class", "title is-1 is-size-2-mobile has-text-centered");
        Element subtitle = el(heroContainer, "h2",
                "class", "subtitle is-4 has-text-centered mt-3");
        text(subtitle, "Welcome to the official documentation of the Raku");
        txt(subtitle, "sup", "®");
        text(subtitle, " programming language!");

        Element section = el(wrapper, "section", "class", "section");
        Element container = el(section, "div", "class", "container px-4");
        Element columns = el(container, "div", "class", "columns is-multiline");

        addCard(columns, "column is-one-half", "/introduction",
                "Getting started, Migration guides from other languages, & Tutorials",
                "Documents introducing the language for various audiences.",
                "fa-graduation-cap", null);
        addCard(columns, "column is-one-half", "/reference", "Language References",
                "Documents explaining the various conceptual parts of the language.",
                "fa-book", null);
        addCard(columns, "column is-one-third", "/types", "Type Reference",
                "Index of built-in classes, roles and enums.", "fa-layer-group", null);
        addCard(columns, "column is-one-third", "/routines", "Routine Reference",
                "Index of built-in subroutines and methods.", "fa-paperclip", null);
        addCard(columns, "column is-one-third", "/miscellaneous", "Miscellaneous",
                "Documents explaining experimental topics and Raku programs rather than the language itself.",
                "fa-code", null);
        addCard(columns, "column is-one-half", "/language/faq",
                "FAQs (Frequently Asked Questions)",
                "A collection of questions that have cropped up often, along with answers.",
                null, "faq");
        addCard(columns, "column is-one-half", "/language/community", "Community",
                "Information about the Raku development community, email lists, IRC and IRC bots, and blogs.",
                null, "community");

        Element linksBlock = el(wrapper, "div", "class", "raku links-block");
        Element linksContainer = el(linksBlock, "div", "class", "container px-4 py-5");
        Element linkColumns = el(linksContainer, "div", "class", "columns is-vcentered");
        Element hashtagColumn = el(linkColumns, "div", "class", "column is-one-third has-text-centered");
        Element pt = el(hashtagColumn, "div", "class", "pt-5");
        Element hashtagIcon = el(pt, "span", "class", "icon is-large");
        svgPath(hashtagIcon, "0 0 448 512",
                "M440.667 182.109l7.143-40c1.313-7.355-4.342-14.109-11.813-14.109h-74.81l14.623-81.891C377.123 38.754 371.468 32 363.997 32h-40.632a12 12 0 0 0-11.813 9.891L296.175 128H197.54l14.623-81.891C213.477 38.754 207.822 32 200.35 32h-40.632a12 12 0 0 0-11.813 9.891L132.528 128H53.432a12 12 0 0 0-11.813 9.891l-7.143 40C33.163 185.246 38.818 192 46.289 192h74.81L98.242 320H19.146a12 12 0 0 0-11.813 9.891l-7.143 40C-1.123 377.246 4.532 384 12.003 384h74.81L72.19 465.891C70.877 473.246 76.532 480 84.003 480h40.632a12 12 0 0 0 11.813-9.891L151.826 384h98.634l-14.623 81.891C234.523 473.246 240.178 480 247.65 480h40.632a12 12 0 0 0 11.813-9.891L315.472 384h79.096a12 12 0 0 0 11.813-9.891l7.143-40c1.313-7.355-4.342-14.109-11.813-14.109h-74.81l22.857-128h79.096a12 12 0 0 0 11.813-9.891zM261.889 320h-98.634l22.857-128h98.634l-22.857 128z",
                "fa-hashtag fa-w-14", "hashtag");

        Element resourceColumn = el(linkColumns, "div", "class", "column is-two-thirds");
        Element resourceColumns = el(resourceColumn, "div", "class", "columns px-4");
        addResourceList(resourceColumns, "Community",
                new String[][]{
                        {"https://www.reddit.com/r/rakulang/", "Reddit"},
                        {"https://fosstodon.org/@rakulang", "Mastodon"},
                        {"https://www.facebook.com/groups/1595443877388632/", "Facebook"},
                        {"https://stackoverflow.com/questions/tagged/raku", "Stack Overflow"}
                });
        addResourceList(resourceColumns, "Resources",
                new String[][]{
                        {"https://raku.guide/", "The Raku Guide"},
                        {"https://perl6book.com/", "Books"},
                        {"https://www.raku.org/community/rosettacode", "Rosetta Code"}
                });
        addResourceList(resourceColumns, "Explore",
                new String[][]{
                        {"https://planet.raku.org/", "Raku Blog Aggregator"},
                        {"https://rakudoweekly.blog/", "Rakudo Weekly"},
                        {"https://perlweeklychallenge.org/", "The Weekly Challenge"},
                        {"https://raku-advent.blog/", "Raku Advent Calendar"}
                });
    }

    private static void addResourceList(Element parent, String heading, String[][] entries) {
        Element column = el(parent, "div", "class", "column");
        txt(column, "p", heading, "class", "head");
        Element list = el(column, "ul");
        for (String[] entry : entries) {
            Element item = el(list, "li");
            link(item, entry[0], entry[1]);
        }
    }

    private static void buildFooter(Element body) {
        Element footer = el(body, "footer", "class", "footer main-footer");
        Element container = el(footer, "div", "class", "container px-4");
        Element level = el(container, "nav", "class", "level");
        Element left = el(level, "div", "class", "level-left");
        Element about = el(left, "div", "class", "level-item");
        link(about, "/about", "About");
        Element theme = el(left, "div", "class", "level-item");
        el(theme, "a", "id", "toggle-theme");
        text(theme.getLastChild(), "Toggle theme");
        Element commit = el(left, "div", "class", "level-item", "title", "0ead45c 2026-04-04");
        txt(commit, "a", "Commit");

        Element right = el(level, "div", "class", "level-right");
        Element license = el(right, "div", "class", "level-item");
        link(license, "/license", "License");
    }

    public static void main(String[] args) throws Exception {
        if (args.length != 1) {
            throw new IllegalArgumentException("Usage: java IndexHtmlGenerator <output-file>");
        }

        DocumentBuilderFactory factory = DocumentBuilderFactory.newInstance();
        factory.setNamespaceAware(false);
        document = factory.newDocumentBuilder().getDOMImplementation()
                .createDocument(null, "html",
                        factory.newDocumentBuilder().getDOMImplementation()
                                .createDocumentType("html", null, null));

        Element html = document.getDocumentElement();
        html.setAttribute("lang", "en");
        html.setAttribute("class", "fontawesome-i2svg-active fontawesome-i2svg-complete");
        html.setAttribute("style", "scroll-padding-top:60px");

        buildHead(html);
        Element body = el(html, "body", "class", "has-navbar-fixed-top");
        buildNavbar(body);
        buildHome(body);
        buildFooter(body);

        Transformer transformer = TransformerFactory.newInstance().newTransformer();
        transformer.setOutputProperty(OutputKeys.METHOD, "html");
        transformer.setOutputProperty(OutputKeys.ENCODING, "UTF-8");
        transformer.setOutputProperty(OutputKeys.OMIT_XML_DECLARATION, "yes");
        transformer.setOutputProperty(OutputKeys.INDENT, "yes");
        try (FileOutputStream output = new FileOutputStream(Path.of(args[0]).toFile())) {
            transformer.transform(new DOMSource(document), new StreamResult(output));
        }
    }
}
