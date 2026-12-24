#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "68e4c2805c7e795884bb2785e450a556a5c33b227a10f9b492f60bb959dc1caf", "source_sha256": "e48c1623d8fdce193daf72caa7d76d4da5acf28c8842186c21c07f8cfddb5613", "target_language": "python"}
# index.html — portiert nach python
# Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/eggdrop/index.html
# auch in: OpenClaw@gateway2:skills/scripting-utils/references/eggdrop/index.html
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

from __future__ import annotations

import argparse
import html
from pathlib import Path
from typing import Any


class Element:
    def __init__(self, tag: str, children: list[Any] | None = None, **attrs: str):
        self.tag = tag
        self.children = children or []
        self.attrs = attrs


def e(tag: str, *children: Any, **attrs: str) -> Element:
    return Element(tag, list(children), **attrs)


def render(node: Any) -> str:
    if isinstance(node, str):
        return html.escape(node, quote=False)
    if not isinstance(node, Element):
        return "".join(render(child) for child in node)

    attrs = "".join(
        f' {name.replace("_", "-")}="{html.escape(value, quote=True)}"'
        for name, value in node.attrs.items()
    )
    if node.tag in {"meta", "link", "input"}:
        return f"<{node.tag}{attrs} />"
    return f"<{node.tag}{attrs}>" + "".join(render(child) for child in node.children) + f"</{node.tag}>"


def a(href: str, text: str, **attrs: str) -> Element:
    return e("a", text, href=href, **attrs)


def navigation_group(caption: str, entries: list[tuple[str, str, list[tuple[str, str]]]]) -> Element:
    items = []
    for title, href, _children in entries:
        items.append(
            e(
                "li",
                a(href, title, **{"class": "reference internal"}),
                **{"class": "toctree-l1"},
            )
        )
    return [
        e(
            "p",
            e("span", caption, **{"class": "caption-text"}),
            **{"class": "caption", "role": "heading"},
        ),
        e("ul", *items),
    ]


def contents_group(caption: str, entries: list[tuple[str, str, list[tuple[str, str]]]]) -> Element:
    items = []
    for title, href, children in entries:
        nested = [
            e(
                "li",
                a(href + "#" + fragment, child_title, **{"class": "reference internal"}),
                **{"class": "toctree-l2"},
            )
            for child_title, fragment in children
        ]
        items.append(
            e(
                "li",
                a(href, title, **{"class": "reference internal"}),
                e("ul", *nested) if nested else "",
                **{"class": "toctree-l1"},
            )
        )
    return e(
        "div",
        e(
            "p",
            e("span", caption, **{"class": "caption-text"}),
            **{"class": "caption", "role": "heading"},
        ),
        e("ul", *items),
        **{"class": "toctree-wrapper compound"},
    )


installing = [
    ("README", "install/readme.html", [
        ("Notice", "notice"), ("What is Eggdrop?", "what-is-eggdrop"),
        ("How to Get Eggdrop", "how-to-get-eggdrop"),
        ("System Pre-Requisites", "system-pre-requisites"),
        ("Minimum Requirements", "minimum-requirements"),
        ("Quick Startup", "quick-startup"), ("Upgrading", "upgrading"),
        ("Command Line", "command-line"), ("Auto-starting Eggdrop", "auto-starting-eggdrop"),
        ("Documentation", "documentation"), ("Obtaining Help", "obtaining-help"),
    ]),
    ("Installing Eggdrop", "install/install.html", [
        ("Quick Startup", "quick-startup"),
        ("Cygwin Requirements (Windows)", "cygwin-requirements-windows"),
        ("Modules", "modules"),
    ]),
    ("Upgrading Eggdrop", "install/upgrading.html", [
        ("How to Upgrade", "how-to-upgrade"),
        ("Must-read changes for Eggdrop v1.10", "must-read-changes-for-eggdrop-v1-10"),
    ]),
]

using = [
    ("Eggdrop Features", "using/features.html", []),
    ("Eggdrop Core Settings", "using/core.html", [
        ("Executable Path", "executable-path"), ("Basic Settings", "basic-settings"),
        ("Log Files", "log-files"), ("Console Settings", "console-settings"),
        ("File and Directory Settings", "file-and-directory-settings"),
        ("Botnet/Dcc/Telnet Settings", "botnet-dcc-telnet-settings"),
        ("Advanced Settings", "advanced-settings"), ("SSL Settings", "ssl-settings"),
        ("Modules", "modules"), ("Scripts", "scripts"),
    ]),
    ("The Party Line", "using/partyline.html", []),
    ("Eggdrop Autoscripts", "using/autoscripts.html", [
        ("Autoscripts usage", "autoscripts-usage"),
        ("Autoscripts File Structure", "autoscripts-file-structure"),
        ("Development hints", "development-hints"), ("Tcl Commands", "tcl-commands"),
    ]),
    ("Users and Flags", "using/users.html", []),
    ("Bans, Invites, and Exempts", "using/bans.html", []),
    ("Botnet Sharing and Linking", "using/botnet.html", [
        ("What is a botnet?", "what-is-a-botnet"), ("Terms", "terms"),
        ("Example bottrees", "example-bottrees"), ("Bot Flags", "bot-flags"),
        ("Adding and linking bots", "adding-and-linking-bots"),
        ("Using botflags", "using-botflags"),
        ("Making bots share user records", "making-bots-share-user-records"),
        ("Using certificates to authenticate Eggdrops", "using-certificates-to-authenticate-eggdrops"),
    ]),
    ("IPv6 support", "using/ipv6.html", [
        ("About", "about"), ("Installation", "installation"), ("Usage", "usage"),
        ("CTCP CHAT/CHAT4/CHAT6", "ctcp-chat-chat4-chat6"), ("Settings", "settings"),
    ]),
    ("TLS support", "using/tls.html", [
        ("About", "about"), ("Installation", "installation"), ("Usage", "usage"),
        ("Keys, certificates and authentication", "keys-certificates-and-authentication"),
        ("SSL/TLS Settings", "ssl-tls-settings"),
    ]),
    ("IRCv3 support", "using/ircv3.html", [
        ("About", "about"), ("Usage", "usage"),
        ("Supported CAP capabilities", "supported-cap-capabilities"), ("Errata", "errata"),
    ]),
    ("Account tracking in Eggdrop", "using/accounts.html", [
        ("Required Server Capabilities", "required-server-capabilities"),
        ("Enabling Eggdrop Account Tracking", "enabling-eggdrop-account-tracking"),
        ("Checking Account-tracking Status", "checking-account-tracking-status"),
        ("Determining if a Server Supports Account Capabilities", "determining-if-a-server-supports-account-capabilities"),
        ("Best-Effort Account Tracking", "best-effort-account-tracking"),
        ("Using Accounts with Tcl Scripts", "using-accounts-with-tcl-scripts"),
    ]),
    ("Encryption/Hashing", "using/pbkdf2info.html", [
        ("Background", "background"), ("Usage", "usage"), ("Tcl Interface", "tcl-interface"),
    ]),
    ("Using the Python Module", "using/python.html", [
        ("System Requirements", "system-requirements"), ("Loading Python", "loading-python"),
        ("Reloading Python Scripts", "reloading-python-scripts"),
        ("Multithreading and async", "multithreading-and-async"),
        ("Eggdrop Python Commands", "eggdrop-python-commands"),
        ("Writing an Eggdrop Python script", "writing-an-eggdrop-python-script"),
    ]),
    ("Twitch", "using/twitchinfo.html", [
        ("Disclaimer", "disclaimer"), ("Registering with Twitch", "registering-with-twitch"),
        ("Editing the config file", "editing-the-config-file"),
        ("Twitch web UI functions", "twitch-web-ui-functions"),
        ("Twitch IRC limitations", "twitch-irc-limitations"),
    ]),
    ("Advanced Tips", "using/tricks.html", [
        ("Renaming commands", "renaming-commands"), ("Keeping Logs", "keeping-logs"),
        ("Self-logging", "self-logging"),
        ("Modifying Default Strings", "modifying-default-strings"),
        ("Modularizing Your Config File", "modularizing-your-config-file"),
        ("Variables in Your Config", "variables-in-your-config"),
    ]),
    ("Textfile Substitutions", "using/text-sub.html", []),
    ("Eggdrop Tcl Commands", "using/tcl-commands.html", [
        ("Output Commands", "output-commands"),
        ("User Record Manipulation Commands", "user-record-manipulation-commands"),
        ("Channel Commands", "channel-commands"), ("DCC Commands", "dcc-commands"),
        ("Notes Module", "notes-module"), ("Assoc Module", "assoc-module"),
        ("Compress Module", "compress-module"), ("Filesys Module", "filesys-module"),
        ("PBKDF2 Module", "pbkdf2-module"),
        ("Miscellaneous Commands", "miscellaneous-commands"),
        ("Global Variables", "global-variables"), ("Binds", "binds"),
        ("Control Procedures", "control-procedures"),
        ("TCP Connections", "tcp-connections"), ("Match Characters", "match-characters"),
    ]),
    ("Eggdrop Twitch Tcl Commands", "using/twitch-tcl-commands.html", [
        ("Commands", "commands"), ("Binds", "binds"),
    ]),
    ("Patching Eggdrop", "using/patch.html", [
        ("Submitting a patch via GitHub", "submitting-a-patch-via-github"),
    ]),
]

tutorials = [
    ("Setting Up Eggdrop", "tutorials/setup.html", [
        ("Prerequisites", "prerequisites"), ("The super-short version", "the-super-short-version"),
        ("Getting the source", "getting-the-source"), ("Installation", "installation"),
        ("Configuration", "configuration"), ("Starting the Eggdrop", "starting-the-eggdrop"),
    ]),
    ("Common First Steps", "tutorials/firststeps.html", [
        ("Log on to the partyline", "log-on-to-the-partyline"),
        ("Common first steps", "id1"),
        ("Automatically restarting an Eggdrop", "automatically-restarting-an-eggdrop"),
        ("Authenticating with NickServ", "authenticating-with-nickserv"),
        ("Setting up SASL authentication", "setting-up-sasl-authentication"),
    ]),
    ("Enabling TLS Security on Eggdrop", "tutorials/tlssetup.html", [
        ("Pre-requisites", "pre-requisites"),
        ("Connecting to a TLS-enabled IRC server", "connecting-to-a-tls-enabled-irc-server"),
        ("Protecting Botnet Communications", "protecting-botnet-communications"),
        ("Additional Information", "additional-information"),
    ]),
    ("Sharing Userfiles", "tutorials/userfilesharing.html", [
        ("How to share userfiles- the super-short version", "how-to-share-userfiles-the-super-short-version"),
        ("Explaining the Linking/Sharing Process", "explaining-the-linking-sharing-process"),
    ]),
    ("Writing an Eggdrop Tcl Script", "tutorials/firstscript.html", []),
    ("Writing a Basic Eggdrop Module", "tutorials/module.html", [
        ("Module Header", "module-header"), ("Required Code", "required-code"),
        ("Adding a Partyline Command", "adding-a-partyline-command"),
        ("Adding a Tcl Command", "adding-a-tcl-command"),
        ("Adding a Tcl Bind", "adding-a-tcl-bind"),
    ]),
]

modules = [
    ("Eggdrop Module Information", "modules/index.html", [
        ("What are modules?", "what-are-modules"),
        ("How to install a module", "how-to-install-a-module"),
        ("Can I compile Eggdrop without dynamic modules? (Static compile)", "can-i-compile-eggdrop-without-dynamic-modules-static-compile"),
    ]),
    ("Modules included with Eggdrop", "modules/included.html", [
        ("Assoc Module", "../modules/mod/assoc.html"),
        ("Blowfish Module", "../modules/mod/blowfish.html"),
        ("Channels Module", "../modules/mod/channels.html"),
        ("Compress Module", "../modules/mod/compress.html"),
        ("Console Module", "../modules/mod/console.html"),
        ("CTCP Module", "../modules/mod/ctcp.html"),
        ("DNS Module", "../modules/mod/dns.html"),
        ("Filesys Module", "../modules/mod/filesys.html"),
        ("Ident Module", "../modules/mod/ident.html"),
        ("IRC Module", "../modules/mod/irc.html"),
        ("Notes Module", "../modules/mod/notes.html"),
        ("PBKDF2 Module", "../modules/mod/pbkdf2.html"),
        ("Python Module", "../modules/mod/python.html"),
        ("Seen Module", "../modules/mod/seen.html"),
        ("Server Module", "../modules/mod/server.html"),
        ("Share Module", "../modules/mod/share.html"),
        ("Transfer Module", "../modules/mod/transfer.html"),
        ("Twitch Module", "../modules/mod/twitch.html"),
        ("Woobie Module", "../modules/mod/woobie.html"),
        ("Uptime Module", "../modules/mod/uptime.html"),
    ]),
    ("How to Write an Eggdrop Module", "modules/writing.html", [
        ("Module requirements", "module-requirements"),
        ("What to do with a module?", "what-to-do-with-a-module"),
    ]),
    ("Eggdrop Bind Internals", "modules/internals.html", [
        ("General Workflow To Create a New Bind", "general-workflow-to-create-a-new-bind"),
        ("Adding a New Bind Type to the Bind Table", "adding-a-new-bind-type-to-the-bind-table"),
        ("Adding Bind Functionality", "adding-bind-functionality"),
        ("Using the Bind in Tcl", "using-the-bind-in-tcl"),
        ("Triggering any Bind", "triggering-any-bind"), ("C Binding", "c-binding"),
        ("C Handler", "c-handler"), ("Summary", "summary"),
    ]),
]

about = [
    ("About Eggdrop", "about/about.html", []),
    ("Boring legal stuff", "about/legal.html", []),
]

groups = [
    ("Installing Eggdrop", installing),
    ("Using Eggdrop", using),
    ("Tutorials", tutorials),
    ("Eggdrop Modules", modules),
    ("About Eggdrop", about),
]

head = e(
    "head",
    e("meta", charset="utf-8"),
    e("meta", name="viewport", content="width=device-width, initial-scale=1.0"),
    e("meta", name="viewport", content="width=device-width, initial-scale=1"),
    e("title", "Eggdrop, an open source IRC bot — Eggdrop 1.10.1 documentation"),
    e("link", rel="stylesheet", type="text/css", href="_static/pygments.css?v=03e43079"),
    e("link", rel="stylesheet", type="text/css", href="_static/eggdrop.css?v=ab48a1b6"),
    e("script", src="_static/documentation_options.js?v=290de6c6"),
    e("script", src="_static/doctools.js?v=9bcbadda"),
    e("script", src="_static/sphinx_highlight.js?v=dc90522c"),
    e("link", rel="search", title="Search", href="search.html"),
    e("link", rel="next", title="README", href="install/readme.html"),
)

sidebar_children: list[Any] = [
    e("h3", "Table of Contents"),
]
for caption, entries in groups:
    sidebar_children.extend(navigation_group(caption, entries))

sidebar_children.append(
    e(
        "div",
        e("h3", "Search", style="margin-top: 1.5em;"),
        e(
            "form",
            e("input", type="text", name="q"),
            e("input", type="submit", value="Go"),
            **{"class": "search", "action": "search.html", "method": "get"},
        ),
        role="search",
    )
)

intro = e(
    "section",
    e(
        "h1",
        "Eggdrop, an open source IRC bot",
        a("#eggdrop-an-open-source-irc-bot", "¶", **{"class": "headerlink", "title": "Link to this heading"}),
    ),
    e(
        "p",
        "Eggdrop is a free, open source software program built to assist in managing an IRC channel. "
        "It is the world’s oldest actively-maintained IRC bot and was designed to be easily used and "
        "expanded on via it’s ability to run Tcl scripts. Eggdrop can join IRC channels and perorm "
        "automated tasks such as protecting the channel from abuse, assisting users obtain their "
        "op/voice status, provide information and greetings, host games, etc.",
    ),
    e(
        "section",
        e(
            "h2",
            "Some things you can do with Eggdrop",
            a("#some-things-you-can-do-with-eggdrop", "¶", **{"class": "headerlink", "title": "Link to this heading"}),
        ),
        e("p", "Eggdrop has a large number of features, such as:"),
        e(
            "ul",
            e("li", e("p", a("using/users.html", "Channel Management", **{"class": "reference external"}))),
            e("li", e("p", "Running Tcl Scripts")),
            e("li", e("p", a("using/ircv3.html", "Integration of the most current IRCv3 capabilities", **{"class": "reference external"}))),
            e("li", e("p", a("using/botnet.html", "The ability to link multiple Eggdrops together and share userfiles", **{"class": "reference external"}))),
            e("li", e("p", a("using/tls.html", "TLS Support", **{"class": "reference external"}))),
            e("li", e("p", a("using/ipv6.html", "IPv6 Support", **{"class": "reference external"}))),
            e("li", e("p", a("using/twitchinfo.html", "Twitch Support", **{"class": "reference external"}))),
            e("li", e("p", "… and much much more!")),
            **{"class": "simple"},
        ),
        id="some-things-you-can-do-with-eggdrop",
    ),
    e(
        "section",
        e(
            "h2",
            "How to get Eggdrop",
            a("#how-to-get-eggdrop", "¶", **{"class": "headerlink", "title": "Link to this heading"}),
        ),
        e(
            "p",
            "The Eggdrop project source code is hosted at ",
            a("https://github.com/eggheads/eggdrop", "https://github.com/eggheads/eggdrop", **{"class": "reference external"}),
            ". You can clone it via git, or alternatively a copy of the current stable snapshot is located at ",
            a("https://geteggdrop.com", "https://geteggdrop.com", **{"class": "reference external"}),
            ". Additional information can be found on the official Eggdrop webpage at ",
            a("https://www.eggheads.org", "https://www.eggheads.org", **{"class": "reference external"}),
            ". For more information, see ",
            a("install/install.html", "Installing Eggdrop", **{"class": "reference external"}),
        ),
        id="how-to-get-eggdrop",
    ),
    e(
        "section",
        e(
            "h2",
            "How to install Eggdrop",
            a("#how-to-install-eggdrop", "¶", **{"class": "headerlink", "title": "Link to this heading"}),
        ),
        e(
            "section",
            e(
                "h3",
                "Installation Pre-requisites",
                a("#installation-pre-requisites", "¶", **{"class": "headerlink", "title": "Link to this heading"}),
            ),
            e(
                "p",
                "Eggdrop requires Tcl (and its development header files) to be present on the system it is compiled on. "
                "It is also strongly encouraged to install openssl (and its development header files) to enable "
                "TLS-protected network communication.",
            ),
            id="installation-pre-requisites",
        ),
        e(
            "section",
            e(
                "h3",
                "Installation",
                a("#installation", "¶", **{"class": "headerlink", "title": "Link to this heading"}),
            ),
            e("p", "A guide to quickly installing Eggdrop can be found here."),
            id="installation",
        ),
        id="how-to-install-eggdrop",
    ),
    e(
        "section",
        e(
            "h2",
            "Where to find more help",
            a("#where-to-find-more-help", "¶", **{"class": "headerlink", "title": "Link to this heading"}),
        ),
        e("p", "The Eggheads development team can be found lurking on #eggdrop on the Libera network (irc.libera.chat)."),
        *[contents_group(caption, entries) for caption, entries in groups],
        id="where-to-find-more-help",
    ),
    id="eggdrop-an-open-source-irc-bot",
)

header = e(
    "div",
    e(
        "div",
        e("div", a("#", "Eggdrop 1.10.1 documentation"), **{"class": "headertitle"}),
        e(
            "div",
            a("install/readme.html", "next", title="README", accesskey="N"),
            **{"class": "rel", "role": "navigation", "aria-label": "related navigation"},
        ),
        **{"class": "header"},
    ),
    **{"class": "header-wrapper", "role": "banner"},
)

document = e(
    "div",
    e(
        "div",
        e("div", *sidebar_children, **{"class": "sidebar"}),
        e(
            "div",
            e(
                "div",
                e(
                    "div",
                    intro,
                    e("div", **{"class": "clearer"}),
                    **{"class": "body", "role": "main"},
                ),
                **{"class": "bodywrapper"},
            ),
            **{"class": "documentwrapper"},
        ),
        **{"class": "content"},
    ),
    e("div", **{"class": "clearer"}),
    **{"class": "content-wrapper"},
)

footer = e(
    "div",
    e(
        "div",
        e(
            "div",
            e(
                "div",
                a("install/readme.html", "next", title="README"),
                **{"role": "navigation", "aria-label": "related navigaton"},
            ),
            e("div", role="note", **{"aria-label": "source link"}),
            **{"class": "left"},
        ),
        e(
            "div",
            e(
                "div",
                "© Copyright 2025, Eggheads. Last updated on Aug 15, 2025. Created using ",
                a("https://www.sphinx-doc.org/", "Sphinx"),
                " 8.2.3.",
                **{"class": "footer", "role": "contentinfo"},
            ),
            **{"class": "right"},
        ),
        e("div", **{"class": "clearer"}),
        **{"class": "footer"},
    ),
    **{"class": "footer-wrapper"},
)

page = Element(
    "html",
    [
        head,
        e(
            "body",
            header,
            document,
            footer,
        ),
    ],
    lang="en",
    data_content_root="./",
)

doctype = "<!DOCTYPE html>\n"
output = doctype + render(page) + "\n"


def main() -> None:
    parser = argparse.ArgumentParser(description="Generate the Eggdrop documentation index page.")
    parser.add_argument("output", help="Path of the HTML file to write")
    args = parser.parse_args()
    Path(args.output).write_text(output, encoding="utf-8")


if __name__ == "__main__":
    main()
