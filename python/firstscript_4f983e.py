#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "820c22ca2be01ce153e733cc820f3756628d67b3a58e7b6a620619cdb15e0bcc", "source_sha256": "4f983e18647beafe2b9b2b47b22a387ea65bb995eabb76e5206fc5b0ebb175d2", "target_language": "python"}
# firstscript.html — portiert nach python
# Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/eggdrop/firstscript.html
# auch in: OpenClaw@gateway2:skills/scripting-utils/references/eggdrop/firstscript.html
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

import argparse
import html
from pathlib import Path


VOID_ELEMENTS = {"area", "base", "br", "col", "embed", "hr", "img", "input", "link", "meta", "param", "source", "track", "wbr"}


def element(name, *children, **attrs):
    normalized = {}
    for key, value in attrs.items():
        if key.endswith("_"):
            key = key[:-1]
        normalized[key.replace("_", "-")] = value
    return (name, normalized, children)


def render(node):
    if isinstance(node, str):
        return html.escape(node, quote=False)
    name, attrs, children = node
    attributes = "".join(
        f' {key}="{html.escape(str(value), quote=True)}"'
        for key, value in attrs.items()
        if value is not None
    )
    if name in VOID_ELEMENTS:
        return f"<{name}{attributes} />"
    return f"<{name}{attributes}>" + "".join(render(child) for child in children) + f"</{name}>"


def highlighted(*lines):
    return element(
        "div",
        element("div", element("pre", element("span", "\n"), *lines)),
        class_="highlight-default notranslate",
    )


def code_line(*parts):
    return element("span", *parts)


def span(text, cls):
    return element("span", text, class_=cls)


def nav_item(label, href, current=False):
    classes = "toctree-l1 current" if current else "toctree-l1"
    link_attrs = {"class_": "current reference internal", "href": "#"} if current else {
        "class_": "reference internal",
        "href": href,
    }
    return element("li", element("a", label, **link_attrs), class_=classes)


def sidebar_list(items, current=False):
    return element("ul", *[nav_item(label, href, is_current) for label, href, is_current in items],
                   class_="current" if current else None)


def caption(text):
    return element(
        "p",
        element("span", text, class_="caption-text"),
        class_="caption",
        role="heading",
    )


def link(text, href, **attrs):
    return element("a", text, href=href, **attrs)


def para(*children):
    return element("p", *children)


def heading(text):
    return element("h1", text, link("¶", "#writing-an-eggdrop-tcl-script", class_="headerlink",
                                    title="Link to this heading"))


def table_row(*cells, row_class=None):
    return element(
        "tr",
        *[
            element("td", cell, colspan="2") for cell in cells
        ],
        class_=row_class,
    )


def source_block(lines):
    return element(
        "div",
        element("div", element("pre", element("span", "\n"), *lines)),
        class_="highlight-default notranslate",
    )


def main():
    parser = argparse.ArgumentParser(description="Erzeugt die Eggdrop-Tcl-Skript-Dokumentation als HTML.")
    parser.add_argument("output", help="Datei, in die das HTML-Dokument geschrieben wird")
    args = parser.parse_args()

    installing = [
        ("README", "../install/readme.html", False),
        ("Installing Eggdrop", "../install/install.html", False),
        ("Upgrading Eggdrop", "../install/upgrading.html", False),
    ]
    using = [
        ("Eggdrop Features", "../using/features.html", False),
        ("Eggdrop Core Settings", "../using/core.html", False),
        ("The Party Line", "../using/partyline.html", False),
        ("Eggdrop Autoscripts", "../using/autoscripts.html", False),
        ("Users and Flags", "../using/users.html", False),
        ("Bans, Invites, and Exempts", "../using/bans.html", False),
        ("Botnet Sharing and Linking", "../using/botnet.html", False),
        ("IPv6 support", "../using/ipv6.html", False),
        ("TLS support", "../using/tls.html", False),
        ("IRCv3 support", "../using/ircv3.html", False),
        ("Account tracking in Eggdrop", "../using/accounts.html", False),
        ("Encryption/Hashing", "../using/pbkdf2info.html", False),
        ("Using the Python Module", "../using/python.html", False),
        ("Twitch", "../using/twitchinfo.html", False),
        ("Advanced Tips", "../using/tricks.html", False),
        ("Textfile Substitutions", "../using/text-sub.html", False),
        ("Eggdrop Tcl Commands", "../using/tcl-commands.html", False),
        ("Eggdrop Twitch Tcl Commands", "../using/twitch-tcl-commands.html", False),
        ("Patching Eggdrop", "../using/patch.html", False),
    ]
    tutorials = [
        ("Setting Up Eggdrop", "setup.html", False),
        ("Common First Steps", "firststeps.html", False),
        ("Enabling TLS Security on Eggdrop", "tlssetup.html", False),
        ("Sharing Userfiles", "userfilesharing.html", False),
        ("Writing an Eggdrop Tcl Script", "#", True),
        ("Writing a Basic Eggdrop Module", "module.html", False),
    ]
    modules = [
        ("Eggdrop Module Information", "../modules/index.html", False),
        ("Modules included with Eggdrop", "../modules/included.html", False),
        ("How to Write an Eggdrop Module", "../modules/writing.html", False),
        ("Eggdrop Bind Internals", "../modules/internals.html", False),
    ]
    about = [
        ("About Eggdrop", "../about/about.html", False),
        ("Boring legal stuff", "../about/legal.html", False),
    ]

    sidebar = element(
        "div",
        element("h3", "Table of Contents"),
        caption("Installing Eggdrop"),
        sidebar_list(installing),
        caption("Using Eggdrop"),
        sidebar_list(using),
        caption("Tutorials"),
        sidebar_list(tutorials, current=True),
        caption("Eggdrop Modules"),
        sidebar_list(modules),
        caption("About Eggdrop"),
        sidebar_list(about),
        element(
            "div",
            element("h3", "Search", style="margin-top: 1.5em;"),
            element(
                "form",
                element("input", type="text", name="q"),
                element("input", type="submit", value="Go"),
                class_="search",
                action="../search.html",
                method="get",
            ),
            role="search",
        ),
        class_="sidebar",
    )

    script_example = source_block([
        "# GreetScript.tcl\n"
        "# Version: 1.0\n"
        "# Author: Geo <geo@eggheads.org>\n"
        "#\n"
        "# Description:\n"
        "# A simple script that greets users as they join a channel\n"
        "#\n"
        "### Config Section ###\n"
        "# How would you like the bot to gree users?\n"
        "# 0 - via public message to channel\n"
        "# 1 - via private message\n"
        "set pmsg 0\n"
        "# What message would you like to send to users when they join?\n"
        "set greetmsg \"Hi! Welcome to the channel!\"\n"
        "### DO NOT EDIT BELOW HERE UNLESS YOU KNOW WHAT YOU ARE DOING! ###\n\n"
        "bind join - * greet\n\n"
        "proc greet {nick uhost hand chan} {\n"
        "  global pmsg\n"
        "  global greetmsg\n"
        "  if {$pmsg} {\n"
        "    putserv \"PRIVMSG $nick :$greetmsg\"\n"
        "  } else {\n"
        "    putserv \"PRIVMSG $chan :$greetmsg\"\n"
        "  }\n"
        "}\n\n"
        "putlog \"greetscript.tcl v1.0 by Geo\"\n"
    ])

    header_example = highlighted(
        code_line(span("# GreetScript.tcl", "c1"), "\n"),
        code_line(span("# Version: 1.0", "c1"), "\n"),
        code_line(span("# Author: Geo <geo@eggheads.org> or #eggdrop on Libera", "c1"), "\n"),
        code_line(span("#", "c1"), "\n"),
        code_line(span("# Description:", "c1"), "\n"),
        code_line(span("# A simple script that greets users as they join a channel", "c1"), "\n"),
    )

    config_example = highlighted(
        code_line(span("### Config Section ###", "c1"), "\n"),
        code_line(span("# How would you like the bot to gree users?", "c1"), "\n"),
        code_line(span("# 0 - via public message to channel", "c1"), "\n"),
        code_line(span("# 1 - via private message", "c1"), "\n"),
        code_line(span("set", "nb"), " ", span("pmsg", "n"), " ", span("0", "mi"), "\n"),
        code_line(span("# What message would you like to send to users when they join?", "c1"), "\n"),
        code_line(span("set", "nb"), " ", span("greetmsg", "n"), " ", span('"Hi! Welcome to the channel!"', "s2"), "\n"),
        code_line(span("### DO NOT EDIT BELOW HERE UNLESS YOU KNOW WHAT YOU ARE DOING! ###", "c1"), "\n"),
    )

    bind_example = highlighted(
        code_line(span("bind", "n"), " ", span("join", "n"), " ", span("-", "o"), " ", span("*", "o"), " ", span("greet", "n"), "\n")
    )

    proc_example = highlighted(
        code_line(
            span("proc", "n"), " ", span("greet", "n"), " ",
            span("{", "p"), span("nick", "n"), " ", span("uhost", "n"), " ",
            span("hand", "n"), " ", span("chan", "n"), span("}", "p"), " ",
            span("{", "p"), "\n"
        )
    )

    globals_example = highlighted(
        code_line(span("global", "k"), " ", span("pmsg", "n"), "\n"),
        code_line(span("global", "k"), " ", span("greetmsg", "n"), "\n"),
    )

    if_example = highlighted(
        code_line(span("if", "k"), " ", span("{", "p"), span("pmsg", "n"), span("}", "p"), "\n"),
        code_line("  ", span("putserv", "n"), " ", span('"PRIVMSG $nick :$greetmsg"', "s2"), "\n"),
        code_line(span("}", "p"), " ", span("else", "k"), " ", span("{", "p"), "\n"),
        code_line("  ", span("putserv", "n"), " ", span('"PRIVMSG $chan :$greetmsg"', "s2"), "\n"),
        code_line(span("}", "p"), "\n"),
    )

    putlog_example = highlighted(
        code_line(span("putlog", "n"), " ", span('"greetscript.tcl v1.0 by Geo"', "s2"), "\n")
    )

    document_body = element(
        "section",
        heading("Writing an Eggdrop Tcl Script"),
        para(
            "So you want to write an Eggdrop Tcl script, but you don’t really know where\n"
            "to begin. This file will give you a very basic idea about what Eggdrop\n"
            "scripting is like, using a ",
            element("em", "very"),
            " simple script that may help you get\n"
            "started with your own scripts.",
        ),
        para(
            "This guide assumes you know a bit about Eggdrops and IRC. You should have\n"
            "already installed Eggdrop. The bot should not be on any important or busy\n"
            "channels (development bots can be annoying if your script has bugs). If you\n"
            "plan on doing a lot of development, enable the .tcl and .set commands, and\n"
            "make sure nobody else has access to your bot. The .tcl and .set commands\n"
            "are helpful in debugging and testing your code."
        ),
        para(
            "First, read through the script. Very few commands are listed here intentionally,\n"
            "but as you want to develop more advanced scripts, you will definitely want to\n"
            "get familiar with the ",
            link("core Tcl language commands", "https://www.tcl.tk/man/tcl8.6/TclCmd/contents.htm",
                 class_="reference external"),
            ", especially the string- and list-related commands, as well as Eggdrop’s own library of custom Tcl commands, located in ",
            link("tcl-commands.doc", "https://docs.eggheads.org/using/tcl-commands.html",
                 class_="reference external"),
        ),
        para(
            "If you have the .tcl command enabled, you can load a script by typing\n"
            "‘.tcl source script/file.tcl’ to load it. Otherwise, add it to your config\n"
            "file like normal (examples to do so are at the bottom of the config file) and\n"
            "‘.rehash’ or ‘.restart’ your bot."
        ),
        para("Let’s look at a very basic example script that greets users as they join a channel:"),
        script_example,
        para(
            "Whew! There’s a lot going on here. You’ll generally see scripts broken into a few key parts- the header, the config section, and the code section. Ok, let’s go over this piece by piece. First, the header of the script:"
        ),
        header_example,
        para(
            "Any line prefixed by a # means it is comment, and thus ignored. You can type whatever you want, and it won’t matter. When writing scripts (especially if you want to give them to other people, it is good to use comments in the code to show what you’re doing. Here though, we use it to describe what the script is and, most importantly, who wrote it! Let’s give credit where credit is due, right? You may want to give users a way to contact you as well."
        ),
        para("Next, let’s look at the configuration section:"),
        config_example,
        para(
            "To make scripts easy to use, you’ll want to have a section that allows users to easily change the way the script operates, without having to edit the script itself. Here, we have two settings: one that controls which method the Eggdrop uses to greet a user, and a second with the message to greet the user with. Sure, we could hard-code that into the code section below, but in larger scripts that makes things harder to find, and also forces you to potentially have to make the same change multiple times in code. Why not make it simple and do it once, up top? Notice the settings do not have #s in front of them- they are variables that will be used by the script later on. And of course, the standard ominous warning not to change anything below!"
        ),
        para("Now, let’s look start to dissect the actual code!:"),
        bind_example,
        para(
            "This is a bind. This sets up an action that Eggdrop will react to. You can read ",
            link("all the binds that Eggdrop uses here.", "https://docs.eggheads.org/using/tcl-commands.html",
                 class_="reference external"),
            " Generally, we like to place all binds towards the top of the script so that they are together and easy to find. Now, let’s look at documentation of the bind join together."
        ),
        element(
            "table",
            element("thead", table_row(element("p", "bind JOIN"), row_class="row-odd"),
                    class_=""),
            element(
                "tbody",
                element("tr", element("td", element("p", "bind join <flags> <mask> <proc>"), colspan="2"),
                        class_="row-even"),
                element(
                    "tr",
                    element("td", element("p", "procname <nick> <user@host> <handle> <channel>"), colspan="2"),
                    class_="row-odd",
                ),
                element(
                    "tr",
                    element(
                        "td",
                        element(
                            "p",
                            "Description: triggered by someone joining the channel. The mask in the bind is matched against “#channel ",
                            link("nick!user@host", "mailto:nick!user%40host", class_="reference external"),
                            "” and can contain wildcards.",
                        ),
                        colspan="2",
                    ),
                    class_="row-even",
                ),
            ),
            class_="docutils align-default",
        ),
        para(
            "So here, we can start to match the bind listed in the code to how it is described in the documentation. The first term after the bind command is ‘join’, showing that it is a join bind, which means the action we define here will take place each time a user joins a channel. The next term is ‘mask’, and it says it is in the form “#channel ",
            link("nick!user@host", "mailto:nick!user%40host", class_="reference external"),
            "”. This is where we can start to refine exactly when this bind is triggered. If we want it to work for every person joining every channel Eggdrop is on, then a simple ‘*’ will suffice here- that will match everything. If we wanted this bind to only work in #foo, then the mask would be “#foo *”. If we wanted to greet users on every channel, but only those who are on AOL, the mask would be “* ",
            link("*!*@*.aol.com", "mailto:%2A!%2A%40%2A%2Eaol%2Ecom", class_="reference external"),
            "”. Finally the ‘proc’ argument is the name of the Tcl proc we want to call, where the code that actually ",
            element("em", "does stuff"),
            " is located."
        ),
        para("So to sum up this line from the example script: When a user joins on any channel and with any hostmask, run the code located in proc ‘greet’."),
        para("Now that we told the Eggdrop what action to look for, we need to tell it what to do when that action occurs!:"),
        proc_example,
        para(
            "This is how we declare a Tcl proc. As we said above, this is where the magic happens. To set up the proc (this will look differently for different binds), lets refer back to the bind JOIN documentation. The second line shows ",
            element("code", element("span", "procname <nick> <user@host> <handle> <channel>", class_="pre"),
                    class_="docutils literal notranslate"),
            ". Eggdrop does a lot of stuff in the background when a bind is triggered, and this is telling you how Eggdrop will present that information to you. Here, Eggdrop is telling you it is going to pass the proc you created four variables: One that contains the nickname of the person who triggered the bind (in this case, the user who joined), the ",
            link("user@host", "mailto:user%40host", class_="reference external"),
            " of that user, the handle of that user (if the user has one on the bot), and the channel that the bind was triggered on."
        ),
        para(
            "So let’s say someone with the nickname Geo with a hostmask of ",
            link("awesome@aol.com", "mailto:awesome%40aol%2Ecom", class_="reference external"),
            " joined #sexystuff and that person is not added to the bot as a user. Eggdrop will pass 4 values to the variables you set up in that proc: The first variable will get the value “Geo”, the second “",
            link("awesome@aol.com", "mailto:awesome%40aol%2Ecom", class_="reference external"),
            "”, the third “*”, and the fourth “#sexystuff”. (That third value was a trick, we didn’t talk about that- if the user is not added to the bot, handle will get a “*” as a value). Now, let’s use those variables!"
        ),
        globals_example,
        para(
            "This is a simple one- because we’re using variables declared in the main body of the script (remember way up top?), we have to tell this proc to use that variable, not not create a new local variable for this proc."
        ),
        para("And finally, let’s actually send a message to the user:"),
        if_example,
        para(
            "Here, we’re going to check if pmsg is true (any value that is not 0) and, if yes, send a private message to the user. If pmsg is not true (it is 0), then we will send the message to the channel. You can see that the first putserv message sends a PRIVMSG message to $nick - this is the nickname of the user that joined, and that Eggdrop stored for us in the first variable of the proc, which we called ‘nick’. The second putserv message will send a PRIVMSG message to the $chan - this is the channel the user joined, and that Eggdrop stored for us in the fourth variable of the proc, which we called ‘chan’."
        ),
        para("And finally: get the credit you deserve when the script loads!:"),
        putlog_example,
        para(
            "Like your variables at the top of the script, this line is not inside a Tcl proc and will execute when the script is loaded. You can put this or any other initialization code you want to run."
        ),
        para("And there you have it- your first script! Take this, modify it and experiment. A few challenges for you:"),
        element(
            "ul",
            element("li", para("How can you configure which channel it should run on, without hard-coding it into the bind? (Maybe with a variable…)")),
            element("li", para("How can you configure it to only message a user with the nickname “FancyPants”? (Sounds like something a bind could handle)")),
            element("li", para("How can you delay the message from sending by 5 seconds? (Hint: utimer)")),
            element("li", para("How can you send different messages to different channels? (A new setting may be in order…)")),
            element("li", para("How can you get the bot to not greet itself when it joins the channel? (Eggdrop stores its own nickname in a variable called $botnick)")),
            element("li", para("How can you add the person joining the channel’s nickname to the greet message? (You can put variables inside variables…)")),
            class_="simple",
        ),
        para(
            "If you want to try these out, join #eggdrop on Libera and check your answers (and remember, there are dozens of ways to do this, so a) don’t be defensive of your choices, and b) take others’ answers with a grain of salt!)"
        ),
        para("Copyright (C) 2003 - 2025 Eggheads Development Team"),
        id="writing-an-eggdrop-tcl-script",
    )

    head = element(
        "head",
        element("meta", charset="utf-8"),
        element("meta", name="viewport", content="width=device-width, initial-scale=1.0"),
        element("meta", name="viewport", content="width=device-width, initial-scale=1"),
        element("title", "Writing an Eggdrop Tcl Script — Eggdrop 1.10.1rc2 documentation"),
        element("link", rel="stylesheet", type="text/css", href="../_static/pygments.css?v=03e43079"),
        element("link", rel="stylesheet", type="text/css", href="../_static/eggdrop.css?v=ab48a1b6"),
        element("script", src="../_static/documentation_options.js?v=290de6c6"),
        element("script", src="../_static/doctools.js?v=9bcbadda"),
        element("script", src="../_static/sphinx_highlight.js?v=dc90522c"),
        element("link", rel="search", title="Search", href="../search.html"),
        element("link", rel="next", title="Writing a Basic Eggdrop Module", href="module.html"),
        element("link", rel="prev", title="Sharing Userfiles", href="userfilesharing.html"),
    )

    related_top = element(
        "div",
        link("previous", "userfilesharing.html", title="Sharing Userfiles", accesskey="P"),
        " | ",
        link("next", "module.html", title="Writing a Basic Eggdrop Module", accesskey="N"),
        role="navigation",
        aria_label="related navigation",
    )
    header = element(
        "div",
        element(
            "div",
            element("div", link("Eggdrop 1.10.1rc2 documentation", "../index.html"), class_="headertitle"),
            related_top,
            class_="header",
        ),
        class_="header-wrapper",
        role="banner",
    )

    footer = element(
        "div",
        element(
            "div",
            element(
                "div",
                element(
                    "div",
                    link("previous", "userfilesharing.html", title="Sharing Userfiles"),
                    " | ",
                    link("next", "module.html", title="Writing a Basic Eggdrop Module"),
                    role="navigation",
                    aria_label="related navigaton",
                ),
                element("div", role="note", aria_label="source link"),
                class_="left",
            ),
            element(
                "div",
                element(
                    "div",
                    "© Copyright 2025, Eggheads.\n"
                    "      Last updated on Aug 15, 2025.\n"
                    "      Created using ",
                    link("Sphinx", "https://www.sphinx-doc.org/"),
                    " 8.2.3.",
                    class_="footer",
                    role="contentinfo",
                ),
                class_="right",
            ),
            element("div", class_="clearer"),
            class_="footer",
        ),
        class_="footer-wrapper",
    )

    body = element(
        "body",
        header,
        element(
            "div",
            element(
                "div",
                sidebar,
                element(
                    "div",
                    element(
                        "div",
                        element(
                            "div",
                            document_body,
                            element("div", class_="clearer"),
                            class_="body",
                            role="main",
                        ),
                        class_="bodywrapper",
                    ),
                    class_="documentwrapper",
                ),
                class_="content",
            ),
            element("div", class_="clearer"),
            class_="content-wrapper",
        ),
        footer,
    )

    html_document = "<!DOCTYPE html>\n" + render(
        element("html", head, body, lang="en", data_content_root="../")
    ) + "\n"
    Path(args.output).write_text(html_document, encoding="utf-8")


if __name__ == "__main__":
    main()
