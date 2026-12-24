// abstraction-provenance: {"artifact_sha256": "26f63bddc90a9c294411256acd4a83014b1e91d59cfcbc9905a2038697a33351", "source_sha256": "e48c1623d8fdce193daf72caa7d76d4da5acf28c8842186c21c07f8cfddb5613", "target_language": "fsharp"}
// index.html — portiert nach fsharp
// Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/eggdrop/index.html
// auch in: OpenClaw@gateway2:skills/scripting-utils/references/eggdrop/index.html
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO
open System.Text

type Node =
    | Text of string
    | Element of string * (string * string) list * Node list

type Entry =
    { Href: string
      Title: string
      Children: Entry list }

let text value = Text value

let element name attributes children =
    Element(name, attributes, children)

let entry href title children =
    { Href = href
      Title = title
      Children = children }

let leaf href title = entry href title []

let page path title subsections =
    entry path title (subsections |> List.map (fun (id, label) -> leaf (path + "#" + id) label))

let attr name value = name, value

let escapeText (value: string) =
    value
        .Replace("&", "&amp;")
        .Replace("<", "&lt;")
        .Replace(">", "&gt;")

let escapeAttribute (value: string) =
    escapeText value
        .Replace("\"", "&quot;")

let voidElements = set [ "meta"; "link"; "input" ]

let rec render node =
    match node with
    | Text value -> escapeText value
    | Element(name, attributes, children) ->
        let renderedAttributes =
            attributes
            |> List.map (fun (key, value) -> " " + key + "=\"" + escapeAttribute value + "\"")
            |> String.concat ""

        if voidElements.Contains name then
            "<" + name + renderedAttributes + " />"
        else
            "<" + name + renderedAttributes + ">"
            + (children |> List.map render |> String.concat "")
            + "</" + name + ">"

let a href title children =
    element "a" [ attr "href" href ] (text title :: children)

let internalLink href title =
    element "a" [ attr "class" "reference internal"; attr "href" href ] [ text title ]

let externalLink href title =
    element "a" [ attr "class" "reference external"; attr "href" href ] [ text title ]

let tocGroups: (string * Entry list) list =
    [
        "Installing Eggdrop",
        [
            page "install/readme.html" "README"
                [
                    "notice", "Notice"
                    "what-is-eggdrop", "What is Eggdrop?"
                    "how-to-get-eggdrop", "How to Get Eggdrop"
                    "system-pre-requisites", "System Pre-Requisites"
                    "minimum-requirements", "Minimum Requirements"
                    "quick-startup", "Quick Startup"
                    "upgrading", "Upgrading"
                    "command-line", "Command Line"
                    "auto-starting-eggdrop", "Auto-starting Eggdrop"
                    "documentation", "Documentation"
                    "obtaining-help", "Obtaining Help"
                ]
            page "install/install.html" "Installing Eggdrop"
                [
                    "quick-startup", "Quick Startup"
                    "cygwin-requirements-windows", "Cygwin Requirements (Windows)"
                    "modules", "Modules"
                ]
            page "install/upgrading.html" "Upgrading Eggdrop"
                [
                    "how-to-upgrade", "How to Upgrade"
                    "must-read-changes-for-eggdrop-v1-10", "Must-read changes for Eggdrop v1.10"
                ]
        ]
        "Using Eggdrop",
        [
            leaf "using/features.html" "Eggdrop Features"
            page "using/core.html" "Eggdrop Core Settings"
                [
                    "executable-path", "Executable Path"
                    "basic-settings", "Basic Settings"
                    "log-files", "Log Files"
                    "console-settings", "Console Settings"
                    "file-and-directory-settings", "File and Directory Settings"
                    "botnet-dcc-telnet-settings", "Botnet/Dcc/Telnet Settings"
                    "advanced-settings", "Advanced Settings"
                    "ssl-settings", "SSL Settings"
                    "modules", "Modules"
                    "scripts", "Scripts"
                ]
            leaf "using/partyline.html" "The Party Line"
            page "using/autoscripts.html" "Eggdrop Autoscripts"
                [
                    "autoscripts-usage", "Autoscripts usage"
                    "autoscripts-file-structure", "Autoscripts File Structure"
                    "development-hints", "Development hints"
                    "tcl-commands", "Tcl Commands"
                ]
            leaf "using/users.html" "Users and Flags"
            leaf "using/bans.html" "Bans, Invites, and Exempts"
            page "using/botnet.html" "Botnet Sharing and Linking"
                [
                    "what-is-a-botnet", "What is a botnet?"
                    "terms", "Terms"
                    "example-bottrees", "Example bottrees"
                    "bot-flags", "Bot Flags"
                    "adding-and-linking-bots", "Adding and linking bots"
                    "using-botflags", "Using botflags"
                    "making-bots-share-user-records", "Making bots share user records"
                    "using-certificates-to-authenticate-eggdrops", "Using certificates to authenticate Eggdrops"
                ]
            page "using/ipv6.html" "IPv6 support"
                [
                    "about", "About"
                    "installation", "Installation"
                    "usage", "Usage"
                    "ctcp-chat-chat4-chat6", "CTCP CHAT/CHAT4/CHAT6"
                    "settings", "Settings"
                ]
            page "using/tls.html" "TLS support"
                [
                    "about", "About"
                    "installation", "Installation"
                    "usage", "Usage"
                    "keys-certificates-and-authentication", "Keys, certificates and authentication"
                    "ssl-tls-settings", "SSL/TLS Settings"
                ]
            page "using/ircv3.html" "IRCv3 support"
                [
                    "about", "About"
                    "usage", "Usage"
                    "supported-cap-capabilities", "Supported CAP capabilities"
                    "errata", "Errata"
                ]
            page "using/accounts.html" "Account tracking in Eggdrop"
                [
                    "required-server-capabilities", "Required Server Capabilities"
                    "enabling-eggdrop-account-tracking", "Enabling Eggdrop Account Tracking"
                    "checking-account-tracking-status", "Checking Account-tracking Status"
                    "determining-if-a-server-supports-account-capabilities", "Determining if a Server Supports Account Capabilities"
                    "best-effort-account-tracking", "Best-Effort Account Tracking"
                    "using-accounts-with-tcl-scripts", "Using Accounts with Tcl Scripts"
                ]
            page "using/pbkdf2info.html" "Encryption/Hashing"
                [
                    "background", "Background"
                    "usage", "Usage"
                    "tcl-interface", "Tcl Interface"
                ]
            page "using/python.html" "Using the Python Module"
                [
                    "system-requirements", "System Requirements"
                    "loading-python", "Loading Python"
                    "reloading-python-scripts", "Reloading Python Scripts"
                    "multithreading-and-async", "Multithreading and async"
                    "eggdrop-python-commands", "Eggdrop Python Commands"
                    "writing-an-eggdrop-python-script", "Writing an Eggdrop Python script"
                ]
            page "using/twitchinfo.html" "Twitch"
                [
                    "disclaimer", "Disclaimer"
                    "registering-with-twitch", "Registering with Twitch"
                    "editing-the-config-file", "Editing the config file"
                    "twitch-web-ui-functions", "Twitch web UI functions"
                    "twitch-irc-limitations", "Twitch IRC limitations"
                ]
            page "using/tricks.html" "Advanced Tips"
                [
                    "renaming-commands", "Renaming commands"
                    "keeping-logs", "Keeping Logs"
                    "self-logging", "Self-logging"
                    "modifying-default-strings", "Modifying Default Strings"
                    "modularizing-your-config-file", "Modularizing Your Config File"
                    "variables-in-your-config", "Variables in Your Config"
                ]
            leaf "using/text-sub.html" "Textfile Substitutions"
            page "using/tcl-commands.html" "Eggdrop Tcl Commands"
                [
                    "output-commands", "Output Commands"
                    "user-record-manipulation-commands", "User Record Manipulation Commands"
                    "channel-commands", "Channel Commands"
                    "dcc-commands", "DCC Commands"
                    "notes-module", "Notes Module"
                    "assoc-module", "Assoc Module"
                    "compress-module", "Compress Module"
                    "filesys-module", "Filesys Module"
                    "pbkdf2-module", "PBKDF2 Module"
                    "miscellaneous-commands", "Miscellaneous Commands"
                    "global-variables", "Global Variables"
                    "binds", "Binds"
                    "control-procedures", "Control Procedures"
                    "tcp-connections", "TCP Connections"
                    "match-characters", "Match Characters"
                ]
            page "using/twitch-tcl-commands.html" "Eggdrop Twitch Tcl Commands"
                [
                    "commands", "Commands"
                    "binds", "Binds"
                ]
            page "using/patch.html" "Patching Eggdrop"
                [ "submitting-a-patch-via-github", "Submitting a patch via GitHub" ]
        ]
        "Tutorials",
        [
            page "tutorials/setup.html" "Setting Up Eggdrop"
                [
                    "prerequisites", "Prerequisites"
                    "the-super-short-version", "The super-short version"
                    "getting-the-source", "Getting the source"
                    "installation", "Installation"
                    "configuration", "Configuration"
                    "starting-the-eggdrop", "Starting the Eggdrop"
                ]
            page "tutorials/firststeps.html" "Common First Steps"
                [
                    "log-on-to-the-partyline", "Log on to the partyline"
                    "id1", "Common first steps"
                    "automatically-restarting-an-eggdrop", "Automatically restarting an Eggdrop"
                    "authenticating-with-nickserv", "Authenticating with NickServ"
                    "setting-up-sasl-authentication", "Setting up SASL authentication"
                ]
            page "tutorials/tlssetup.html" "Enabling TLS Security on Eggdrop"
                [
                    "pre-requisites", "Pre-requisites"
                    "connecting-to-a-tls-enabled-irc-server", "Connecting to a TLS-enabled IRC server"
                    "protecting-botnet-communications", "Protecting Botnet Communications"
                    "additional-information", "Additional Information"
                ]
            page "tutorials/userfilesharing.html" "Sharing Userfiles"
                [
                    "how-to-share-userfiles-the-super-short-version", "How to share userfiles- the super-short version"
                    "explaining-the-linking-sharing-process", "Explaining the Linking/Sharing Process"
                ]
            leaf "tutorials/firstscript.html" "Writing an Eggdrop Tcl Script"
            page "tutorials/module.html" "Writing a Basic Eggdrop Module"
                [
                    "module-header", "Module Header"
                    "required-code", "Required Code"
                    "adding-a-partyline-command", "Adding a Partyline Command"
                    "adding-a-tcl-command", "Adding a Tcl Command"
                    "adding-a-tcl-bind", "Adding a Tcl Bind"
                ]
        ]
        "Eggdrop Modules",
        [
            page "modules/index.html" "Eggdrop Module Information"
                [
                    "what-are-modules", "What are modules?"
                    "how-to-install-a-module", "How to install a module"
                    "can-i-compile-eggdrop-without-dynamic-modules-static-compile", "Can I compile Eggdrop without dynamic modules? (Static compile)"
                ]
            page "modules/included.html" "Modules included with Eggdrop"
                [
                    "modules-mod-assoc-html", "Assoc Module"
                    "modules-mod-blowfish-html", "Blowfish Module"
                    "modules-mod-channels-html", "Channels Module"
                    "modules-mod-compress-html", "Compress Module"
                    "modules-mod-console-html", "Console Module"
                    "modules-mod-ctcp-html", "CTCP Module"
                    "modules-mod-dns-html", "DNS Module"
                    "modules-mod-filesys-html", "Filesys Module"
                    "modules-mod-ident-html", "Ident Module"
                    "modules-mod-irc-html", "IRC Module"
                    "modules-mod-notes-html", "Notes Module"
                    "modules-mod-pbkdf2-html", "PBKDF2 Module"
                    "modules-mod-python-html", "Python Module"
                    "modules-mod-seen-html", "Seen Module"
                    "modules-mod-server-html", "Server Module"
                    "modules-mod-share-html", "Share Module"
                    "modules-mod-transfer-html", "Transfer Module"
                    "modules-mod-twitch-html", "Twitch Module"
                    "modules-mod-woobie-html", "Woobie Module"
                    "modules-mod-uptime-html", "Uptime Module"
                ]
                |> fun e ->
                    { e with
                        Children =
                            [
                                leaf "modules/mod/assoc.html" "Assoc Module"
                                leaf "modules/mod/blowfish.html" "Blowfish Module"
                                leaf "modules/mod/channels.html" "Channels Module"
                                leaf "modules/mod/compress.html" "Compress Module"
                                leaf "modules/mod/console.html" "Console Module"
                                leaf "modules/mod/ctcp.html" "CTCP Module"
                                leaf "modules/mod/dns.html" "DNS Module"
                                leaf "modules/mod/filesys.html" "Filesys Module"
                                leaf "modules/mod/ident.html" "Ident Module"
                                leaf "modules/mod/irc.html" "IRC Module"
                                leaf "modules/mod/notes.html" "Notes Module"
                                leaf "modules/mod/pbkdf2.html" "PBKDF2 Module"
                                leaf "modules/mod/python.html" "Python Module"
                                leaf "modules/mod/seen.html" "Seen Module"
                                leaf "modules/mod/server.html" "Server Module"
                                leaf "modules/mod/share.html" "Share Module"
                                leaf "modules/mod/transfer.html" "Transfer Module"
                                leaf "modules/mod/twitch.html" "Twitch Module"
                                leaf "modules/mod/woobie.html" "Woobie Module"
                                leaf "modules/mod/uptime.html" "Uptime Module"
                            ] }
            page "modules/writing.html" "How to Write an Eggdrop Module"
                [
                    "module-requirements", "Module requirements"
                    "what-to-do-with-a-module", "What to do with a module?"
                ]
            page "modules/internals.html" "Eggdrop Bind Internals"
                [
                    "general-workflow-to-create-a-new-bind", "General Workflow To Create a New Bind"
                    "adding-a-new-bind-type-to-the-bind-table", "Adding a New Bind Type to the Bind Table"
                    "adding-bind-functionality", "Adding Bind Functionality"
                    "using-the-bind-in-tcl", "Using the Bind in Tcl"
                    "triggering-any-bind", "Triggering any Bind"
                    "c-binding", "C Binding"
                    "c-handler", "C Handler"
                    "summary", "Summary"
                ]
        ]
        "About Eggdrop",
        [
            leaf "about/about.html" "About Eggdrop"
            leaf "about/legal.html" "Boring legal stuff"
        ]
    ]

let renderTocEntry level item =
    let childList =
        if List.isEmpty item.Children then
            []
        else
            [
                element "ul" []
                    (item.Children |> List.map (renderTocEntry (level + 1)))
            ]

    element "li" [ attr "class" ("toctree-l" + string level) ]
        (internalLink item.Href item.Title :: childList)

let renderSidebarGroup (title, items) =
    [
        element "p" [ attr "class" "caption"; attr "role" "heading" ]
            [ element "span" [ attr "class" "caption-text" ] [ text title ] ]
        element "ul" [] (items |> List.map (renderTocEntry 1))
    ]

let renderCompoundGroup (title, items) =
    element "div" [ attr "class" "toctree-wrapper compound" ]
        [
            element "p" [ attr "class" "caption"; attr "role" "heading" ]
                [ element "span" [ attr "class" "caption-text" ] [ text title ] ]
            element "ul" [] (items |> List.map (renderTocEntry 1))
        ]

let heading level id title =
    let headingLink =
        element "a"
            [
                attr "class" "headerlink"
                attr "href" ("#" + id)
                attr "title" "Link to this heading"
            ]
            [ text "¶" ]

    element ("h" + string level) [] [ text title; headingLink ]
    |> fun headingNode ->
        element "section" [ attr "id" id ] [ headingNode ]

let paragraph children = element "p" [] children

let mainBody =
    [
        heading 1 "eggdrop-an-open-source-irc-bot" "Eggdrop, an open source IRC bot"
        |> fun section ->
            match section with
            | Element(_, _, children) ->
                element "section" [ attr "id" "eggdrop-an-open-source-irc-bot" ]
                    (children
                     @ [
                         paragraph
                             [
                                 text "Eggdrop is a free, open source software program built to assist in managing an IRC channel. It is the world’s oldest actively-maintained IRC bot and was designed to be easily used and expanded on via it’s ability to run Tcl scripts. Eggdrop can join IRC channels and perorm automated tasks such as protecting the channel from abuse, assisting users obtain their op/voice status, provide information and greetings, host games, etc."
                             ]
                         heading 2 "some-things-you-can-do-with-eggdrop" "Some things you can do with Eggdrop"
                         |> fun s ->
                             match s with
                             | Element(_, _, h) ->
                                 element "section" [ attr "id" "some-things-you-can-do-with-eggdrop" ]
                                     (h
                                      @ [
                                          paragraph [ text "Eggdrop has a large number of features, such as:" ]
                                          element "ul" [ attr "class" "simple" ]
                                              [
                                                  element "li" [] [ paragraph [ externalLink "using/users.html" "Channel Management" ] ]
                                                  element "li" [] [ paragraph [ text "Running Tcl Scripts" ] ]
                                                  element "li" [] [ paragraph [ externalLink "using/ircv3.html" "Integration of the most current IRCv3 capabilities" ] ]
                                                  element "li" [] [ paragraph [ externalLink "using/botnet.html" "The ability to link multiple Eggdrops together and share userfiles" ] ]
                                                  element "li" [] [ paragraph [ externalLink "using/tls.html" "TLS Support" ] ]
                                                  element "li" [] [ paragraph [ externalLink "using/ipv6.html" "IPv6 Support" ] ]
                                                  element "li" [] [ paragraph [ externalLink "using/twitchinfo.html" "Twitch Support" ] ]
                                                  element "li" [] [ paragraph [ text "… and much much more!" ] ]
                                              ]
                                          heading 2 "how-to-get-eggdrop" "How to get Eggdrop"
                                          |> fun s2 ->
                                              match s2 with
                                              | Element(_, _, h2) ->
                                                  element "section" [ attr "id" "how-to-get-eggdrop" ]
                                                      (h2
                                                       @ [
                                                           paragraph
                                                               [
                                                                   text "The Eggdrop project source code is hosted at "
                                                                   externalLink "https://github.com/eggheads/eggdrop" "https://github.com/eggheads/eggdrop"
                                                                   text ". You can clone it via git, or alternatively a copy of the current stable snapshot is located at "
                                                                   externalLink "https://geteggdrop.com" "https://geteggdrop.com"
                                                                   text ". Additional information can be found on the official Eggdrop webpage at "
                                                                   externalLink "https://www.eggheads.org" "https://www.eggheads.org"
                                                                   text ". For more information, see "
                                                                   externalLink "install/install.html" "Installing Eggdrop"
                                                               ]
                                                           heading 2 "how-to-install-eggdrop" "How to install Eggdrop"
                                                           |> fun s3 ->
                                                               match s3 with
                                                               | Element(_, _, h3) ->
                                                                   element "section" [ attr "id" "how-to-install-eggdrop" ]
                                                                       (h3
                                                                        @ [
                                                                            heading 3 "installation-pre-requisites" "Installation Pre-requisites"
                                                                            |> fun s4 ->
                                                                                match s4 with
                                                                                | Element(_, _, h4) ->
                                                                                    element "section" [ attr "id" "installation-pre-requisites" ]
                                                                                        (h4
                                                                                         @ [
                                                                                             paragraph
                                                                                                 [
                                                                                                     text "Eggdrop requires Tcl (and its development header files) to be present on the system it is compiled on. It is also strongly encouraged to install openssl (and its development header files) to enable TLS-protected network communication."
                                                                                                 ]
                                                                                         ])
                                                                                | _ -> failwith "Invalid section"
                                                                            heading 3 "installation" "Installation"
                                                                            |> fun s5 ->
                                                                                match s5 with
                                                                                | Element(_, _, h5) ->
                                                                                    element "section" [ attr "id" "installation" ]
                                                                                        (h5
                                                                                         @ [
                                                                                             paragraph [ text "A guide to quickly installing Eggdrop can be found here." ]
                                                                                         ])
                                                                                | _ -> failwith "Invalid section"
                                                                        ])
                                                               | _ -> failwith "Invalid section"
                                                           heading 2 "where-to-find-more-help" "Where to find more help"
                                                           |> fun s6 ->
                                                               match s6 with
                                                               | Element(_, _, h6) ->
                                                                   element "section" [ attr "id" "where-to-find-more-help" ]
                                                                       (h6
                                                                        @ [
                                                                            paragraph [ text "The Eggheads development team can be found lurking on #eggdrop on the Libera network (irc.libera.chat)." ]
                                                                            yield! tocGroups |> List.map renderCompoundGroup
                                                                        ])
                                                               | _ -> failwith "Invalid section"
                                                       ])
                                              | _ -> failwith "Invalid section"
                                      ])
                             | _ -> failwith "Invalid section"
                     ])
            | _ -> failwith "Invalid section"
    ]

let sidebar =
    element "div" [ attr "class" "sidebar" ]
        ([
            element "h3" [] [ text "Table of Contents" ]
         ]
         @ (tocGroups |> List.collect renderSidebarGroup)
         @ [
             element "div" [ attr "role" "search" ]
                 [
                     element "h3" [ attr "style" "margin-top: 1.5em;" ] [ text "Search" ]
                     element "form" [ attr "class" "search"; attr "action" "search.html"; attr "method" "get" ]
                         [
                             element "input" [ attr "type" "text"; attr "name" "q" ] []
                             element "input" [ attr "type" "submit"; attr "value" "Go" ] []
                         ]
                 ]
         ])

let head =
    element "head" [] [
        element "meta" [ attr "charset" "utf-8" ] []
        element "meta" [ attr "name" "viewport"; attr "content" "width=device-width, initial-scale=1.0" ] []
        element "meta" [ attr "name" "viewport"; attr "content" "width=device-width, initial-scale=1" ] []
        element "title" [] [ text "Eggdrop, an open source IRC bot — Eggdrop 1.10.1 documentation" ]
        element "link" [ attr "rel" "stylesheet"; attr "type" "text/css"; attr "href" "_static/pygments.css?v=03e43079" ] []
        element "link" [ attr "rel" "stylesheet"; attr "type" "text/css"; attr "href" "_static/eggdrop.css?v=ab48a1b6" ] []
        element "script" [ attr "src" "_static/documentation_options.js?v=290de6c6" ] []
        element "script" [ attr "src" "_static/doctools.js?v=9bcbadda" ] []
        element "script" [ attr "src" "_static/sphinx_highlight.js?v=dc90522c" ] []
        element "link" [ attr "rel" "search"; attr "title" "Search"; attr "href" "search.html" ] []
        element "link" [ attr "rel" "next"; attr "title" "README"; attr "href" "install/readme.html" ] []
    ]

let header =
    element "div" [ attr "class" "header-wrapper"; attr "role" "banner" ]
        [
            element "div" [ attr "class" "header" ]
                [
                    element "div" [ attr "class" "headertitle" ]
                        [ a "#" "Eggdrop 1.10.1 documentation" [] ]
                    element "div" [ attr "class" "rel"; attr "role" "navigation"; attr "aria-label" "related navigation" ]
                        [ element "a" [ attr "href" "install/readme.html"; attr "title" "README"; attr "accesskey" "N" ] [ text "next" ] ]
                ]
        ]

let footer =
    element "div" [ attr "class" "footer-wrapper" ]
        [
            element "div" [ attr "class" "footer" ]
                [
                    element "div" [ attr "class" "left" ]
                        [
                            element "div" [ attr "role" "navigation"; attr "aria-label" "related navigaton" ]
                                [ element "a" [ attr "href" "install/readme.html"; attr "title" "README" ] [ text "next" ] ]
                            element "div" [ attr "role" "note"; attr "aria-label" "source link" ] []
                        ]
                    element "div" [ attr "class" "right" ]
                        [
                            element "div" [ attr "class" "footer"; attr "role" "contentinfo" ]
                                [
                                    text "© Copyright 2025, Eggheads. Last updated on Aug 15, 2025. Created using "
                                    element "a" [ attr "href" "https://www.sphinx-doc.org/" ] [ text "Sphinx" ]
                                    text " 8.2.3."
                                ]
                        ]
                    element "div" [ attr "class" "clearer" ] []
                ]
        ]

let document =
    element "html" [ attr "lang" "en"; attr "data-content_root" "./" ]
        [
            head
            element "body" []
                [
                    header
                    element "div" [ attr "class" "content-wrapper" ]
                        [
                            element "div" [ attr "class" "content" ]
                                [
                                    sidebar
                                    element "div" [ attr "class" "document" ]
                                        [
                                            element "div" [ attr "class" "documentwrapper" ]
                                                [
                                                    element "div" [ attr "class" "bodywrapper" ]
                                                        [
                                                            element "div" [ attr "class" "body"; attr "role" "main" ]
                                                                (mainBody @ [ element "div" [ attr "class" "clearer" ] [] ])
                                                        ]
                                                ]
                                        ]
                                    element "div" [ attr "class" "clearer" ] []
                                ]
                        ]
                    footer
                ]
        ]

[<EntryPoint>]
let main argv =
    if argv.Length <> 1 then
        eprintfn "Usage: program <output-file>"
        1
    else
        let html = "<!DOCTYPE html>" + render document
        File.WriteAllText(argv.[0], html, UTF8Encoding(false))
        0
