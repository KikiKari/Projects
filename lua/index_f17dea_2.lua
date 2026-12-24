#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "90b58538d4897173d03cb06482b8544f3b5fe69bb3142211ab4f3129cb516aa8", "source_sha256": "f17deae3e31b89fd76d250bd20903b36591af417c97b34d987e923632be9ac37", "target_language": "lua"}
-- index.html — portiert nach lua
-- Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/raku/index.html
-- auch in: OpenClaw@gateway2:skills/scripting-utils/references/raku/index.html
-- Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

local function element(name, attrs, ...)
    return {
        name = name,
        attrs = attrs or {},
        children = {...}
    }
end

local function text(value)
    return { text = value }
end

local function escape(value)
    return tostring(value)
        :gsub("&", "&amp;")
        :gsub("<", "&lt;")
        :gsub(">", "&gt;")
        :gsub('"', "&quot;")
        :gsub("'", "&#39;")
end

local void_elements = {
    area = true, base = true, br = true, col = true, embed = true,
    hr = true, img = true, input = true, link = true, meta = true,
    param = true, source = true, track = true, wbr = true
}

local function render(node)
    if type(node) == "string" then
        return escape(node)
    end
    if node.text ~= nil then
        return escape(node.text)
    end

    local out = {"<", node.name}
    for key, value in pairs(node.attrs) do
        if value == true then
            out[#out + 1] = " " .. key
        elseif value ~= false and value ~= nil then
            out[#out + 1] = " " .. key .. '="' .. escape(value) .. '"'
        end
    end
    out[#out + 1] = ">"

    if not void_elements[node.name] then
        for _, child in ipairs(node.children) do
            out[#out + 1] = render(child)
        end
        out[#out + 1] = "</" .. node.name .. ">"
    end
    return table.concat(out)
end

local function E(name, attrs, ...)
    return element(name, attrs, ...)
end

local stylesheets = {
    {"/assets/css/Website.css"},
    {"/assets/css/css/filtered-toc-dark.css", "dark"},
    {"/assets/css/css/filtered-toc-light.css", "light"},
    {"/assets/css/css/rainbow-dark.css", "dark"},
    {"/assets/css/css/rainbow-light.css", "light"},
    {"/assets/css/tm-styling.css"},
    {"/assets/css/tm-light.css", "light"},
    {"/assets/css/tm-dark.css", "dark"},
    {"/assets/css/all.min.css"},
    {"/assets/css/listf-styling-light.css", "light"},
    {"/assets/css/listf-styling-dark.css", "dark"},
    {"/assets/css/typegraph-styling.css"},
    {"/assets/css/typegraph-dark.css", "dark"},
    {"/assets/css/typegraph-light.css", "light"},
    {"/assets/css/css/page-styling-main.css"},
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
    {"https://cdn.jsdelivr.net/npm/@tarekraafat/autocomplete.js@10.2.7/dist/css/autoComplete.min.css"}
}

local scripts = {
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
}

local head = E("head", {},
    E("title", {}, "Raku Documentation | Raku Documentation"),
    E("meta", {charset = "UTF-8"}),
    E("link", {href = "/assets/images/Camelia.ico", rel = "icon", type = "image/x-icon"})
)

for _, stylesheet in ipairs(stylesheets) do
    local attrs = {rel = "stylesheet", href = stylesheet[1]}
    if stylesheet[2] then attrs.title = stylesheet[2] end
    head.children[#head.children + 1] = E("link", attrs)
end

for _, src in ipairs(scripts) do
    head.children[#head.children + 1] = E("script", {src = src})
end

local function nav_link(href, title, label)
    return E("a", {class = "navbar-item", href = href, title = title}, label)
end

local function toggle(id, title, label, on, off)
    return E("label", {class = "centreToggle", title = title, style = "--switch-width: 10.5"},
        E("input", {id = id, type = "checkbox"}),
        E("span", {class = "text"}, label),
        E("span", {class = "on"}, on),
        E("span", {class = "off"}, off)
    )
end

local option_controls = E("div", {class = "box"},
    E("p", {}, "The last search was: ", E("span", {id = "selected-candidate", class = "ss-selected"})),
    E("div", {class = "control is-grouped is-grouped-centered options-search-controls"},
        toggle("options-search-extra", "Include extra information (Alt-E)", "Extra info", "yes", "no"),
        E("p", {}, "The search response can be shortened by excluding the extra information line (Alt-E)"),
        toggle("options-search-loose", "Search engine type Strict/Loose (Alt-L)", "Search type", "loose", "strict"),
        E("p", {}, " The search engine can perform a strict search (only the characters in the search box) or a loose search (Alt-L)"),
        toggle("options-search-headings", "Search in headings (Alt-H)", "Headings", "yes", "no"),
        E("p", {}, "Search through headings in all web-pages (Alt-H)"),
        toggle("options-search-indexed", "Search indexed items (Alt-I)", "Indexed", "yes", "no"),
        E("p", {}, "Search through all indexed items (Alt-I)"),
        toggle("options-search-composite", "Search composite pages (Alt-C)", "Composite", "yes", "no"),
        E("p", {}, "Search in the names of composite pages, which combine similar information from the main web pages (Alt-C)"),
        toggle("options-search-primary", "Search primary sources (Alt-P)", "Primary", "yes", "no"),
        E("p", {}, "Search through the names of the main web pages (Alt-P)"),
        toggle("options-search-newtab", "Open in new tab (Alt-Q)", "New tab", "yes", "no"),
        E("p", {}, "Once a search candidate has been chosen, it can be opened in a new tab or in the current tab (Alt-Q)"),
        E("p", {}, "If all else fails, an item is added to use the Google search engine on the whole site"),
        E("button", {class = "button is-warning", id = "options-search-reset-defaults"}, "Clear options, reset to defaults"),
        E("p", {}, "Exit this page by pressing <Escape>, or clicking on X or on the background.")
    )
)

local options_modal = E("div", {id = "options-search-info", class = "modal"},
    E("div", {class = "modal-background"}),
    E("div", {class = "modal-content"}, option_controls),
    E("button", {class = "modal-close is-large", ["aria-label"] = "close"})
)

local ebook_modal = E("div", {id = "download-ebook", class = "modal"},
    E("div", {class = "modal-background"}),
    E("div", {class = "modal-content"},
        E("div", {class = "box"},
            E("p", {},
                E("a", {href = "/RakuDocumentation.epub", download = true}, "RakuDocumentation.epub"),
                " is a work in progress e-book. It targets the ",
                E("a", {href = "https://www.w3.org/publishing/epub3/"}, "EPUB v3 specification"),
                ". It needs testing on a variety of ereaders (some of which may still implicitly expect compliance with EPUB v2). The CSS definitely needs enhancing (especially for code snippets). The Ebook opens in a Calibre reader, which is available on all operating systems."
            ),
            E("p", {}, "Suggestions are welcome and should be addressed by opening an issue on the Raku/doc-website repository"),
            E("p", {}, "Exit this popup by pressing <Escape>, or clicking on X or on the background.")
        )
    ),
    E("button", {class = "modal-close is-large", ["aria-label"] = "close"})
)

local more_dropdown = E("div", {class = "navbar-item has-dropdown is-hoverable"},
    E("a", {class = "navbar-link"}, "More"),
    E("div", {class = "navbar-dropdown is-right is-rounded"},
        E("hr", {class = "navbar-divider"}),
        E("a", {class = "navbar-item js-modal-trigger", ["data-target"] = "download-ebook"}, "Download E-Book (epub)"),
        E("hr", {class = "navbar-divider"}),
        E("a", {class = "navbar-item", href = "/about"}, "About"),
        E("hr", {class = "navbar-divider"}),
        E("a", {class = "navbar-item has-text-red", href = "https://github.com/raku/doc-website/issues"}, "Report an issue with this site"),
        E("hr", {class = "navbar-divider"}),
        E("a", {class = "navbar-item", href = "https://github.com/raku/doc/issues"}, "Report an issue with the documentation content")
    )
)

local navbar = E("nav", {class = "navbar is-fixed-top is-flex-touch", role = "navigation", ["aria-label"] = "main navigation"},
    E("div", {class = "container is-justify-content-space-around"},
        E("div", {class = "navbar-brand"},
            E("div", {class = "navbar-logo"},
                E("a", {class = "navbar-item", href = "/"},
                    E("img", {src = "/assets/images/camelia-recoloured.png", alt = "Raku", width = "52.83", height = "38"})
                ),
                E("span", {class = "navbar-logo-tm"}, "tm")
            ),
            E("a", {role = "button", class = "navbar-burger burger", ["aria-label"] = "menu", ["aria-expanded"] = "false", ["data-target"] = "navMenu"},
                E("span", {["aria-hidden"] = "true"}),
                E("span", {["aria-hidden"] = "true"}),
                E("span", {["aria-hidden"] = "true"})
            )
        ),
        E("div", {id = "navMenu", class = "navbar-menu"},
            E("div", {class = "navbar-start"},
                nav_link("/introduction", "Getting started, Tutorials, Migration guides", "Introduction"),
                nav_link("/reference", "Fundamentals, General reference", "Reference"),
                nav_link("/miscellaneous", "Programs, Experimental", "Miscellaneous"),
                nav_link("/types", "The core types (classes) available", "Types"),
                nav_link("/routines", "Searchable table of routines", "Routines"),
                nav_link("https://raku.org", "Home page for community", "Raku"),
                E("a", {class = "navbar-item", href = "https://raku.org", title = "Home page for community"}, E("sup", {}, "®")),
                nav_link("https://web.libera.chat/#raku", "IRC live chat", "Chat"),
                more_dropdown
            ),
            E("div", {class = "navbar-end navbar-search-wrapper"},
                E("div", {class = "navbar-item"},
                    E("div", {class = "field has-addons"},
                        E("div", {class = "autoComplete_options"},
                            E("input", {class = "control input", id = "autoComplete", type = "search", dir = "ltr", spellcheck = "false", autocorrect = "off", autocomplete = "off", autocapitalize = "off", placeholder = "🔍 Type f to search for ..."})
                        ),
                        E("div", {class = "control", title = "Search options"},
                            E("a", {class = "button is-primary js-modal-trigger", ["data-target"] = "options-search-info"},
                                E("span", {class = "icon"}, E("i", {class = "fas fa-cogs"}))
                            )
                        )
                    )
                )
            ),
            options_modal
        ),
        ebook_modal
    )
)

local faq_svg = E("svg", {class = "svg-inline--fa fa-question-circle fa-w-16 icon-large", ["aria-hidden"] = "true", ["data-prefix"] = "fas", ["data-icon"] = "question-circle", role = "img", xmlns = "http://www.w3.org/2000/svg", viewBox = "0 0 512 512", ["data-fa-i2svg"] = ""},
    E("path", {fill = "currentColor", d = "M504 256c0 136.997-111.043 248-248 248S8 392.997 8 256C8 119.083 119.043 8 256 8s248 111.083 248 248zM262.655 90c-54.497 0-89.255 22.957-116.549 63.758-3.536 5.286-2.353 12.415 2.715 16.258l34.699 26.31c5.205 3.947 12.621 3.008 16.665-2.122 17.864-22.658 30.113-35.797 57.303-35.797 20.429 0 45.698 13.148 45.698 32.958 0 14.976-12.363 22.667-32.534 33.976C247.128 238.528 216 254.941 216 296v4c0 6.627 5.373 12 12 12h56c6.627 0 12-5.373 12-12v-1.333c0-28.462 83.186-29.647 83.186-106.667 0-58.002-60.165-102-116.531-102zM256 338c-25.365 0-46 20.635-46 46 0 25.364 20.635 46 46 46s46-20.636 46-46c0-25.365-20.635-46-46-46z"})
)

local community_svg = E("svg", {class = "svg-inline--fa fa-user-friends fa-w-20 icon-large", ["aria-hidden"] = "true", ["data-prefix"] = "fas", ["data-icon"] = "user-friends", role = "img", xmlns = "http://www.w3.org/2000/svg", viewBox = "0 0 640 512", ["data-fa-i2svg"] = ""},
    E("path", {fill = "currentColor", d = "M192 256c61.9 0 112-50.1 112-112S253.9 32 192 32 80 82.1 80 144s50.1 112 112 112zm76.8 32h-8.3c-20.8 10-43.9 16-68.5 16s-47.6-6-68.5-16h-8.3C51.6 288 0 339.6 0 403.2V432c0 26.5 21.5 48 48 48h288c26.5 0 48-21.5 48-48v-28.8c0-63.6-51.6-115.2-115.2-115.2zM480 256c53 0 96-43 96-96s-43-96-96-96-96 43-96 96 43 96 96 96zm48 32h-3.8c-13.9 4.8-28.6 8-44.2 8s-30.3-3.2-44.2-8H432c-20.4 0-39.2 5.9-55.7 15.4 24.4 26.3 39.7 61.2 39.7 99.8v38.4c0 2.2-.5 4.3-.6 6.4H592c26.5 0 48-21.5 48-48 0-61.9-50.1-112-112-112z"})
)

local function card(data)
    local icon = data.svg or E("i", {class = "fas " .. data.icon .. " icon-large"})
    return E("div", {class = "column " .. data.column},
        E("div", {class = "card card-home"},
            E("div", {class = "card-content"},
                E("div", {class = "has-text-centered"},
                    E("a", {href = data.href},
                        E("span", {class = "icon is-large has-text-primary"}, icon)
                    )
                ),
                E("div", {class = "content has-text-centered"},
                    E("p", {class = "title is-5 has-text-primary"},
                        E("a", {href = data.href}, data.title)
                    )
                ),
                E("div", {class = "content has-text-centered"}, data.description),
                E("div", {class = "has-text-centered"},
                    E("a", {class = "button is-primary", href = data.href}, E("strong", {}, "Learn more"))
                )
            )
        )
    )
end

local cards = {
    {column = "is-one-half", href = "/introduction", icon = "fa-graduation-cap", title = "Getting started, Migration guides from other languages, & Tutorials", description = "Documents introducing the language for various audiences."},
    {column = "is-one-half", href = "/reference", icon = "fa-book", title = "Language References", description = "Documents explaining the various conceptual parts of the language."},
    {column = "is-one-third", href = "/types", icon = "fa-layer-group", title = "Type Reference", description = "Index of built-in classes, roles and enums."},
    {column = "is-one-third", href = "/routines", icon = "fa-paperclip", title = "Routine Reference", description = "Index of built-in subroutines and methods."},
    {column = "is-one-third", href = "/miscellaneous", icon = "fa-code", title = "Miscellaneous", description = "Documents explaining experimental topics and Raku programs rather than the language itself."},
    {column = "is-one-half", href = "/language/faq", svg = faq_svg, title = "FAQs (Frequently Asked Questions)", description = "A collection of questions that have cropped up often, along with answers."},
    {column = "is-one-half", href = "/language/community", svg = community_svg, title = "Community", description = "Information about the Raku development community, email lists, IRC and IRC bots, and blogs."}
}

local home_columns = E("div", {class = "columns is-multiline"})
for _, data in ipairs(cards) do
    home_columns.children[#home_columns.children + 1] = card(data)
end

local home = E("div", {id = "wrapper"},
    E("section", {class = "hero is-medium is-primary"},
        E("div", {class = "hero-body"},
            E("div", {class = "container"},
                E("h1", {class = "title is-1 is-size-2-mobile has-text-centered"}, "Raku documentation"),
                E("h2", {class = "subtitle is-4 has-text-centered mt-3"},
                    "Welcome to the official documentation of the Raku",
                    E("sup", {}, "®"),
                    " programming language!"
                )
            )
        )
    ),
    E("section", {class = "section"},
        E("div", {class = "container px-4"}, home_columns)
    ),
    E("div", {class = "raku links-block"},
        E("div", {class = "container px-4 py-5"},
            E("div", {class = "columns is-vcentered"},
                E("div", {class = "column is-one-third has-text-centered"},
                    E("div", {class = "pt-5"},
                        E("span", {class = "icon is-large"},
                            E("svg", {class = "svg-inline--fa fa-hashtag fa-w-14 icon-large", ["aria-hidden"] = "true", ["data-prefix"] = "fas", ["data-icon"] = "hashtag", role = "img", xmlns = "http://www.w3.org/2000/svg", viewBox = "0 0 448 512", ["data-fa-i2svg"] = ""},
                                E("path", {fill = "currentColor", d = "M440.667 182.109l7.143-40c1.313-7.355-4.342-14.109-11.813-14.109h-74.81l14.623-81.891C377.123 38.754 371.468 32 363.997 32h-40.632a12 12 0 0 0-11.813 9.891L296.175 128H197.54l14.623-81.891C213.477 38.754 207.822 32 200.35 32h-40.632a12 12 0 0 0-11.813 9.891L132.528 128H53.432a12 12 0 0 0-11.813 9.891l-7.143 40C33.163 185.246 38.818 192 46.289 192h74.81L98.242 320H19.146a12 12 0 0 0-11.813 9.891l-7.143 40C-1.123 377.246 4.532 384 12.003 384h74.81L72.19 465.891C70.877 473.246 76.532 480 84.003 480h40.632a12 12 0 0 0 11.813-9.891L151.826 384h98.634l-14.623 81.891C234.523 473.246 240.178 480 247.65 480h40.632a12 12 0 0 0 11.813-9.891L315.472 384h79.096a12 12 0 0 0 11.813-9.891l7.143-40c1.313-7.355-4.342-14.109-11.813-14.109h-74.81l22.857-128h79.096a12 12 0 0 0 11.813-9.891zM261.889 320h-98.634l22.857-128h98.634l-22.857 128z"})
                            )
                        )
                    )
                ),
                E("div", {class = "column is-two-thirds"},
                    E("div", {class = "columns px-4"},
                        E("div", {class = "column"},
                            E("p", {class = "head"}, "Community"),
                            E("ul", {},
                                E("li", {}, E("a", {href = "https://www.reddit.com/r/rakulang/"}, "Reddit")),
                                E("li", {}, E("a", {href = "https://fosstodon.org/@rakulang"}, "Mastodon")),
                                E("li", {}, E("a", {href = "https://www.facebook.com/groups/1595443877388632/"}, "Facebook")),
                                E("li", {}, E("a", {href = "https://stackoverflow.com/questions/tagged/raku"}, "Stack Overflow"))
                            )
                        ),
                        E("div", {class = "column"},
                            E("p", {class = "head"}, "Resources"),
                            E("ul", {},
                                E("li", {}, E("a", {href = "https://raku.guide/"}, "The Raku Guide")),
                                E("li", {}, E("a", {href = "https://perl6book.com/"}, "Books")),
                                E("li", {}, E("a", {href = "https://www.raku.org/community/rosettacode"}, "Rosetta Code"))
                            )
                        ),
                        E("div", {class = "column"},
                            E("p", {class = "head"}, "Explore"),
                            E("ul", {},
                                E("li", {}, E("a", {href = "https://planet.raku.org/"}, "Raku Blog Aggregator")),
                                E("li", {}, E("a", {href = "https://rakudoweekly.blog/"}, "Rakudo Weekly")),
                                E("li", {}, E("a", {href = "https://perlweeklychallenge.org/"}, "The Weekly Challenge")),
                                E("li", {}, E("a", {href = "https://raku-advent.blog/"}, "Raku Advent Calendar"))
                            )
                        )
                    )
                )
            )
        )
    )
)

local footer = E("footer", {class = "footer main-footer"},
    E("div", {class = "container px-4"},
        E("nav", {class = "level"},
            E("div", {class = "level-left"},
                E("div", {class = "level-item"}, E("a", {href = "/about"}, "About")),
                E("div", {class = "level-item"}, E("a", {id = "toggle-theme"}, "Toggle theme")),
                E("div", {class = "level-item", title = "0ead45c 2026-04-04"}, E("a", {}, "Commit"))
            ),
            E("div", {class = "level-right"},
                E("div", {class = "level-item"}, E("a", {href = "/license"}, "License"))
            )
        )
    )
)

local document = E("html", {lang = "en", class = "fontawesome-i2svg-active fontawesome-i2svg-complete", style = "scroll-padding-top:60px"},
    head,
    E("body", {class = "has-navbar-fixed-top"},
        E("div", {id = "Raku_Documentation", class = "top-of-page"}),
        navbar,
        home,
        footer
    )
)

local output_path = arg[1]
if not output_path then
    io.stderr:write("Usage: lua index.lua OUTPUT_FILE\n")
    os.exit(1)
end

local file, err = io.open(output_path, "wb")
if not file then
    io.stderr:write("Could not open output file: " .. tostring(err) .. "\n")
    os.exit(1)
end

file:write("<!DOCTYPE html>", render(document))
file:close()
