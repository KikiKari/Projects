// abstraction-provenance: {"artifact_sha256": "dc6d70ad7559a374991f86325eb5de9baf02cc682ad766eff75896d2d2351914", "source_sha256": "f17deae3e31b89fd76d250bd20903b36591af417c97b34d987e923632be9ac37", "target_language": "fsharp"}
// index.html — portiert nach fsharp
// Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/raku/index.html
// auch in: OpenClaw@gateway2:skills/scripting-utils/references/raku/index.html
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO
open System.Xml
open System.Xml.Linq

let node (name: string) (attributes: (string * string) list) (children: XNode list) : XNode =
    let element = XElement(XName.Get name)
    for (key, value) in attributes do
        element.SetAttributeValue(XName.Get key, value)
    for child in children do
        element.Add(child)
    element :> XNode

let el name children = node name [] children
let attr name attributes children = node name attributes children
let text value : XNode = XText(value)
let txt value = [ text value ]
let link href label = attr "a" [ "href", href ] (txt label)
let divider = attr "hr" [ "class", "navbar-divider" ] []

let stylesheet href title =
    let attributes =
        [ "rel", "stylesheet"; "href", href ]
        @ (title |> Option.map (fun value -> [ "title", value ]) |> Option.defaultValue [])
    attr "link" attributes []

let script src = attr "script" [ "src", src ] []

let logo =
    el "div" [
        attr "a" [ "class", "navbar-item"; "href", "/" ] [
            attr "img"
                [ "src", "/assets/images/camelia-recoloured.png"
                  "alt", "Raku"
                  "width", "52.83"
                  "height", "38" ] []
        ]
        attr "span" [ "class", "navbar-logo-tm" ] (txt "tm")
    ]

let navLinks =
    [ "/introduction", "Getting started, Tutorials, Migration guides", "Introduction"
      "/reference", "Fundamentals, General reference", "Reference"
      "/miscellaneous", "Programs, Experimental", "Miscellaneous"
      "/types", "The core types (classes) available", "Types"
      "/routines", "Searchable table of routines", "Routines"
      "https://raku.org", "Home page for community", "Raku"
      "https://web.libera.chat/#raku", "IRC live chat", "Chat" ]
    |> List.map (fun (href, title, label) ->
        attr "a" [ "class", "navbar-item"; "href", href; "title", title ]
            (if label = "Raku" then [ text "Raku"; el "sup" (txt "®") ] else txt label))

let moreDropdown =
    attr "div" [ "class", "navbar-item has-dropdown is-hoverable" ] [
        attr "a" [ "class", "navbar-link" ] (txt "More")
        attr "div" [ "class", "navbar-dropdown is-right is-rounded" ] [
            divider
            attr "a" [ "class", "navbar-item js-modal-trigger"; "data-target", "download-ebook" ]
                (txt "Download E-Book (epub)")
            divider
            attr "a" [ "class", "navbar-item"; "href", "/about" ] (txt "About")
            divider
            attr "a" [ "class", "navbar-item has-text-red"; "href", "https://github.com/raku/doc-website/issues" ]
                (txt "Report an issue with this site")
            divider
            attr "a" [ "class", "navbar-item"; "href", "https://github.com/raku/doc/issues" ]
                (txt "Report an issue with the documentation content")
            divider
        ]
    ]

let toggle id title label onLabel offLabel =
    attr "label" [ "class", "centreToggle"; "title", title; "style", "--switch-width: 10.5" ] [
        attr "input" [ "id", id; "type", "checkbox" ] []
        attr "span" [ "class", "text" ] (txt label)
        attr "span" [ "class", "on" ] (txt onLabel)
        attr "span" [ "class", "off" ] (txt offLabel)
    ]

let searchOptions =
    let settings =
        [ "options-search-extra", "Include extra information (Alt-E)", "Extra info", "yes", "no",
          "The search response can be shortened by excluding the extra information line (Alt-E)"
          "options-search-loose", "Search engine type Strict/Loose (Alt-L)", "Search type", "loose", "strict",
          "The search engine can perform a strict search (only the characters in the search box) or a loose search (Alt-L)"
          "options-search-headings", "Search in headings (Alt-H)", "Headings", "yes", "no",
          "Search through headings in all web-pages (Alt-H)"
          "options-search-indexed", "Search indexed items (Alt-I)", "Indexed", "yes", "no",
          "Search through all indexed items (Alt-I)"
          "options-search-composite", "Search composite pages (Alt-C)", "Composite", "yes", "no",
          "Search in the names of composite pages, which combine similar information from the main web pages (Alt-C)"
          "options-search-primary", "Search primary sources (Alt-P)", "Primary", "yes", "no",
          "Search through the names of the main web pages (Alt-P)"
          "options-search-newtab", "Open in new tab (Alt-Q)", "New tab", "yes", "no",
          "Once a search candidate has been chosen, it can be opened in a new tab or in the current tab (Alt-Q)" ]

    let controls =
        settings
        |> List.collect (fun (id, title, label, onLabel, offLabel, description) ->
            [ toggle id title label onLabel offLabel
              el "p" (txt description) ])

    attr "div" [ "id", "options-search-info"; "class", "modal" ] [
        attr "div" [ "class", "modal-background" ] []
        attr "div" [ "class", "modal-content" ] [
            attr "div" [ "class", "box" ] [
                el "p" [
                    text "The last search was: "
                    attr "span" [ "id", "selected-candidate"; "class", "ss-selected" ] []
                ]
                attr "div" [ "class", "control is-grouped is-grouped-centered options-search-controls" ] (
                    controls @ [
                        el "p" (txt "If all else fails, an item is added to use the Google search engine on the whole site")
                        attr "button" [ "class", "button is-warning"; "id", "options-search-reset-defaults" ]
                            (txt "Clear options, reset to defaults")
                        el "p" (txt "Exit this page by pressing <Escape>, or clicking on X or on the background.")
                    ])
            ]
        ]
        attr "button" [ "class", "modal-close is-large"; "aria-label", "close" ] []
    ]

let ebookModal =
    attr "div" [ "id", "download-ebook"; "class", "modal" ] [
        attr "div" [ "class", "modal-background" ] []
        attr "div" [ "class", "modal-content" ] [
            attr "div" [ "class", "box" ] [
                el "p" [
                    attr "a" [ "href", "/RakuDocumentation.epub"; "download", "" ] (txt "RakuDocumentation.epub")
                    text " is a work in progress e-book. It targets the "
                    attr "a" [ "href", "https://www.w3.org/publishing/epub3/" ] (txt "EPUB v3 specification")
                    text ". It needs testing on a variety of ereaders (some of which may still implicitly expect compliance with EPUB v2). The CSS definitely needs enhancing (especially for code snippets). The Ebook opens in a Calibre reader, which is available on all operating systems."
                ]
                el "p" [
                    text "Suggestions are welcome and should be addressed by opening an issue on the Raku/doc-website repository"
                ]
                el "p" (txt "Exit this popup by pressing <Escape>, or clicking on X or on the background.")
            ]
        ]
        attr "button" [ "class", "modal-close is-large"; "aria-label", "close" ] []
    ]

let searchControls =
    attr "div" [ "class", "navbar-end navbar-search-wrapper" ] [
        attr "div" [ "class", "navbar-item" ] [
            attr "div" [ "class", "field has-addons" ] [
                attr "div" [ "class", "autoComplete_options" ] [
                    attr "input"
                        [ "class", "control input"
                          "id", "autoComplete"
                          "type", "search"
                          "dir", "ltr"
                          "spellcheck", "false"
                          "autocorrect", "off"
                          "autocomplete", "off"
                          "autocapitalize", "off"
                          "placeholder", "🔍 Type f to search for ..." ] []
                ]
                attr "div" [ "class", "control"; "title", "Search options" ] [
                    attr "a" [ "class", "button is-primary js-modal-trigger"; "data-target", "options-search-info" ] [
                        attr "span" [ "class", "icon" ] [
                            attr "i" [ "class", "fas fa-cogs" ] []
                        ]
                    ]
                ]
            ]
        ]
    ]

let navbar =
    attr "nav"
        [ "class", "navbar is-fixed-top is-flex-touch"
          "role", "navigation"
          "aria-label", "main navigation" ] [
        attr "div" [ "class", "container is-justify-content-space-around" ] [
            attr "div" [ "class", "navbar-brand" ] [
                logo
                attr "a"
                    [ "role", "button"
                      "class", "navbar-burger burger"
                      "aria-label", "menu"
                      "aria-expanded", "false"
                      "data-target", "navMenu" ] [
                    attr "span" [ "aria-hidden", "true" ] []
                    attr "span" [ "aria-hidden", "true" ] []
                    attr "span" [ "aria-hidden", "true" ] []
                ]
            ]
            attr "div" [ "id", "navMenu"; "class", "navbar-menu" ] [
                attr "div" [ "class", "navbar-start" ] (navLinks @ [ moreDropdown ])
                searchControls
                searchOptions
            ]
            ebookModal
        ]
    ]

let svgIcon viewBox pathData =
    attr "svg"
        [ "class", "svg-inline--fa icon-large"
          "aria-hidden", "true"
          "role", "img"
          "xmlns", "http://www.w3.org/2000/svg"
          "viewBox", viewBox
          "data-fa-i2svg", "" ] [
        attr "path" [ "fill", "currentColor"; "d", pathData ] []
    ]

let cards =
    [ "/introduction", "fa-graduation-cap", "Getting started, Migration guides from other languages, & Tutorials",
      "Documents introducing the language for various audiences.", "is-one-half", None
      "/reference", "fa-book", "Language References",
      "Documents explaining the various conceptual parts of the language.", "is-one-half", None
      "/types", "fa-layer-group", "Type Reference",
      "Index of built-in classes, roles and enums.", "is-one-third", None
      "/routines", "fa-paperclip", "Routine Reference",
      "Index of built-in subroutines and methods.", "is-one-third", None
      "/miscellaneous", "fa-code", "Miscellaneous",
      "Documents explaining experimental topics and Raku programs rather than the language itself.", "is-one-third", None
      "/language/faq", "", "FAQs (Frequently Asked Questions)",
      "A collection of questions that have cropped up often, along with answers.", "is-one-half",
      Some("0 0 512 512", "M504 256c0 136.997-111.043 248-248 248S8 392.997 8 256C8 119.083 119.043 8 256 8s248 111.083 248 248zM262.655 90c-54.497 0-89.255 22.957-116.549 63.758-3.536 5.286-2.353 12.415 2.715 16.258l34.699 26.31c5.205 3.947 12.621 3.008 16.665-2.122 17.864-22.658 30.113-35.797 57.303-35.797 20.429 0 45.698 13.148 45.698 32.958 0 14.976-12.363 22.667-32.534 33.976C247.128 238.528 216 254.941 216 296v4c0 6.627 5.373 12 12 12h56c6.627 0 12-5.373 12-12v-1.333c0-28.462 83.186-29.647 83.186-106.667 0-58.002-60.165-102-116.531-102zM256 338c-25.365 0-46 20.635-46 46 0 25.364 20.635 46 46 46s46-20.636 46-46c0-25.365-20.635-46-46-46z")
      "/language/community", "", "Community",
      "Information about the Raku development community, email lists, IRC and IRC bots, and blogs.", "is-one-half",
      Some("0 0 640 512", "M192 256c61.9 0 112-50.1 112-112S253.9 32 192 32 80 82.1 80 144s50.1 112 112 112zm76.8 32h-8.3c-20.8 10-43.9 16-68.5 16s-47.6-6-68.5-16h-8.3C51.6 288 0 339.6 0 403.2V432c0 26.5 21.5 48 48 48h288c26.5 0 48-21.5 48-48v-28.8c0-63.6-51.6-115.2-115.2-115.2zM480 256c53 0 96-43 96-96s-43-96-96-96-96 43-96 96 43 96 96 96zm48 32h-3.8c-13.9 4.8-28.6 8-44.2 8s-30.3-3.2-44.2-8H432c-20.4 0-39.2 5.9-55.7 15.4 24.4 26.3 39.7 61.2 39.7 99.8v38.4c0 2.2-.5 4.3-.6 6.4H592c26.5 0 48-21.5 48-48 0-61.9-50.1-112-112-112z") ]

let renderCard (href, icon, title, description, size, customSvg) =
    let iconNode =
        match customSvg with
        | Some(viewBox, pathData) -> svgIcon viewBox pathData
        | None -> attr "i" [ "class", "fas " + icon + " icon-large" ] []
    attr "div" [ "class", "column " + size ] [
        attr "div" [ "class", "card card-home" ] [
            attr "div" [ "class", "card-content" ] [
                attr "div" [ "class", "has-text-centered" ] [
                    attr "a" [ "href", href ] [
                        attr "span" [ "class", "icon is-large has-text-primary" ] [ iconNode ]
                    ]
                ]
                attr "div" [ "class", "content has-text-centered" ] [
                    attr "p" [ "class", "title is-5 has-text-primary" ] [
                        link href title
                    ]
                ]
                attr "div" [ "class", "content has-text-centered" ] (txt description)
                attr "div" [ "class", "has-text-centered" ] [
                    attr "a" [ "class", "button is-primary"; "href", href ] [
                        el "strong" (txt "Learn more")
                    ]
                ]
            ]
        ]
    ]

let hashtagPath =
    "M440.667 182.109l7.143-40c1.313-7.355-4.342-14.109-11.813-14.109h-74.81l14.623-81.891C377.123 38.754 371.468 32 363.997 32h-40.632a12 12 0 0 0-11.813 9.891L296.175 128H197.54l14.623-81.891C213.477 38.754 207.822 32 200.35 32h-40.632a12 12 0 0 0-11.813 9.891L132.528 128H53.432a12 12 0 0 0-11.813 9.891l-7.143 40C33.163 185.246 38.818 192 46.289 192h74.81L98.242 320H19.146a12 12 0 0 0-11.813 9.891l-7.143 40C-1.123 377.246 4.532 384 12.003 384h74.81L72.19 465.891C70.877 473.246 76.532 480 84.003 480h40.632a12 12 0 0 0 11.813-9.891L151.826 384h98.634l-14.623 81.891C234.523 473.246 240.178 480 247.65 480h40.632a12 12 0 0 0 11.813-9.891L315.472 384h79.096a12 12 0 0 0 11.813-9.891l7.143-40c1.313-7.355-4.342-14.109-11.813-14.109h-74.81l22.857-128h79.096a12 12 0 0 0 11.813-9.891zM261.889 320h-98.634l22.857-128h98.634l-22.857 128z"

let resourceColumns =
    [ "Community",
      [ "https://www.reddit.com/r/rakulang/", "Reddit"
        "https://fosstodon.org/@rakulang", "Mastodon"
        "https://www.facebook.com/groups/1595443877388632/", "Facebook"
        "https://stackoverflow.com/questions/tagged/raku", "Stack Overflow" ]
      "Resources",
      [ "https://raku.guide/", "The Raku Guide"
        "https://perl6book.com/", "Books"
        "https://www.raku.org/community/rosettacode", "Rosetta Code" ]
      "Explore",
      [ "https://planet.raku.org/", "Raku Blog Aggregator"
        "https://rakudoweekly.blog/", "Rakudo Weekly"
        "https://perlweeklychallenge.org/", "The Weekly Challenge"
        "https://raku-advent.blog/", "Raku Advent Calendar" ] ]

let resourceColumn (heading, items) =
    attr "div" [ "class", "column" ] [
        attr "p" [ "class", "head" ] (txt heading)
        el "ul" (
            items
            |> List.map (fun (href, label) ->
                el "li" [ link href label ])
        )
    ]

let head =
    el "head" [
        el "title" (txt "Raku Documentation | Raku Documentation")
        attr "meta" [ "charset", "UTF-8" ] []
        stylesheet "/assets/images/Camelia.ico" None
        |> fun _ -> stylesheet "/assets/css/Website.css" None
        stylesheet "/assets/css/css/filtered-toc-dark.css" (Some "dark")
        stylesheet "/assets/css/css/filtered-toc-light.css" (Some "light")
        stylesheet "/assets/css/css/rainbow-dark.css" (Some "dark")
        stylesheet "/assets/css/css/rainbow-light.css" (Some "light")
        stylesheet "/assets/css/tm-styling.css" None
        stylesheet "/assets/css/tm-light.css" (Some "light")
        stylesheet "/assets/css/tm-dark.css" (Some "dark")
        stylesheet "/assets/css/all.min.css" None
        stylesheet "/assets/css/listf-styling-light.css" (Some "light")
        stylesheet "/assets/css/listf-styling-dark.css" (Some "dark")
        stylesheet "/assets/css/typegraph-styling.css" None
        stylesheet "/assets/css/typegraph-dark.css" (Some "dark")
        stylesheet "/assets/css/typegraph-light.css" (Some "light")
        stylesheet "/assets/css/css/page-styling-main.css" None
        stylesheet "/assets/css/css/page-styling-dark.css" (Some "dark")
        stylesheet "/assets/css/css/page-styling-light.css" (Some "light")
        stylesheet "/assets/css/css/chyronToggle-dark.css" (Some "dark")
        stylesheet "/assets/css/css/chyronToggle-light.css" (Some "light")
        stylesheet "/assets/css/css/centreToggle-dark.css" (Some "dark")
        stylesheet "/assets/css/css/centreToggle-light.css" (Some "light")
        stylesheet "/assets/css/css/options-search-light.css" (Some "light")
        stylesheet "/assets/css/css/options-search-dark.css" (Some "dark")
        stylesheet "https://cdnjs.cloudflare.com/ajax/libs/highlight.js/11.9.0/styles/atom-one-light.min.css" (Some "light")
        stylesheet "https://cdnjs.cloudflare.com/ajax/libs/highlight.js/11.9.0/styles/atom-one-dark.min.css" (Some "dark")
        stylesheet "https://cdn.jsdelivr.net/npm/@tarekraafat/autocomplete.js@10.2.7/dist/css/autoComplete.min.css" None
        script "https://ajax.googleapis.com/ajax/libs/jquery/3.6.0/jquery.min.js"
        script "/assets/scripts/all.min.js"
        script "/assets/scripts/tableManager.js"
        script "/assets/scripts/filter-script.js"
        script "https://cdn.jsdelivr.net/npm/fuzzysort@2.0.4/fuzzysort.min.js"
        script "https://cdn.jsdelivr.net/npm/@tarekraafat/autocomplete.js@10.2.7/dist/autoComplete.min.js"
        script "/assets/scripts/filtered-toc.js"
        script "https://cdnjs.cloudflare.com/ajax/libs/highlight.js/11.9.0/highlight.min.js"
        script "https://cdnjs.cloudflare.com/ajax/libs/highlight.js/11.9.0/languages/haskell.min.js"
        script "/assets/scripts/options-search.js"
        script "/assets/scripts/page-styling.js"
        script "/assets/scripts/rainbow.js"
    ]

let favicon =
    attr "link"
        [ "href", "/assets/images/Camelia.ico"
          "rel", "icon"
          "type", "image/x-icon" ] []

let headNodes =
    let children = (head :?> XElement).Nodes() |> Seq.toList
    match children with
    | title :: rest ->
        [ title
          attr "meta" [ "charset", "UTF-8" ] []
          favicon ]
        @ (rest |> List.filter (fun n ->
            match n with
            | :? XElement as e -> e.Name.LocalName <> "meta"
            | _ -> true))
    | _ -> [ favicon ]

let body =
    attr "body" [ "class", "has-navbar-fixed-top" ] [
        attr "div" [ "id", "Raku_Documentation"; "class", "top-of-page" ] []
        navbar
        attr "div" [ "id", "wrapper" ] [
            attr "section" [ "class", "hero is-medium is-primary" ] [
                attr "div" [ "class", "hero-body" ] [
                    attr "div" [ "class", "container" ] [
                        attr "h1" [ "class", "title is-1 is-size-2-mobile has-text-centered" ]
                            (txt "Raku documentation")
                        attr "h2" [ "class", "subtitle is-4 has-text-centered mt-3" ] [
                            text "Welcome to the official documentation of the Raku"
                            el "sup" (txt "®")
                            text " programming language!"
                        ]
                    ]
                ]
            ]
            attr "section" [ "class", "section" ] [
                attr "div" [ "class", "container px-4" ] [
                    attr "div" [ "class", "columns is-multiline" ] (
                        (cards |> List.map renderCard)
                        @ [
                            text "<!-- Card ends -->"
                            text "<!-- Columns ends -->"
                        ])
                ]
            ]
            attr "div" [ "class", "raku links-block" ] [
                attr "div" [ "class", "container px-4 py-5" ] [
                    attr "div" [ "class", "columns is-vcentered" ] [
                        attr "div" [ "class", "column is-one-third has-text-centered" ] [
                            attr "div" [ "class", "pt-5" ] [
                                attr "span" [ "class", "icon is-large" ] [
                                    svgIcon "0 0 448 512" hashtagPath
                                ]
                            ]
                        ]
                        attr "div" [ "class", "column is-two-thirds" ] [
                            attr "div" [ "class", "columns px-4" ] (
                                resourceColumns |> List.map resourceColumn
                            )
                        ]
                    ]
                ]
            ]
        ]
        attr "footer" [ "class", "footer main-footer" ] [
            attr "div" [ "class", "container px-4" ] [
                attr "nav" [ "class", "level" ] [
                    attr "div" [ "class", "level-left" ] [
                        attr "div" [ "class", "level-item" ] [
                            link "/about" "About"
                        ]
                        attr "div" [ "class", "level-item" ] [
                            attr "a" [ "id", "toggle-theme" ] (txt "Toggle theme")
                        ]
                        attr "div" [ "class", "level-item"; "title", "0ead45c 2026-04-04" ] [
                            attr "a" [] (txt "Commit")
                        ]
                    ]
                    attr "div" [ "class", "level-right" ] [
                        attr "div" [ "class", "level-item" ] [
                            link "/license" "License"
                        ]
                    ]
                ]
            ]
        ]
    ]

let root =
    attr "html"
        [ "lang", "en"
          "class", "fontawesome-i2svg-active fontawesome-i2svg-complete"
          "style", "scroll-padding-top:60px" ]
        (headNodes @ [ body ])
    :?> XElement

[<EntryPoint>]
let main argv =
    if argv.Length <> 1 then
        invalidArg "argv" "Pass the output HTML file path as the only argument."

    let document =
        XDocument(
            XDocumentType("html", null, null, null),
            root
        )

    let settings = XmlWriterSettings()
    settings.Encoding <- System.Text.UTF8Encoding(false)
    settings.Indent <- true
    settings.OmitXmlDeclaration <- true
    settings.NewLineChars <- Environment.NewLine

    use writer = XmlWriter.Create(argv.[0], settings)
    document.Save(writer)
    0
