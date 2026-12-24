#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "46726735cda7c69c7dae1babff88daf017ffcc49ae184602bcfdc7502cf8b4b9", "source_sha256": "4f983e18647beafe2b9b2b47b22a387ea65bb995eabb76e5206fc5b0ebb175d2", "target_language": "javascript"}
// firstscript.html — portiert nach javascript
// Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/eggdrop/firstscript.html
// auch in: OpenClaw@gateway2:skills/scripting-utils/references/eggdrop/firstscript.html
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

const fs = require("node:fs");

function el(tag, attrs = {}, ...children) {
  return { tag, attrs, children: children.flat(Infinity).filter(child => child !== null && child !== undefined) };
}

function text(value) {
  return { text: String(value) };
}

function escapeHtml(value) {
  return String(value)
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;");
}

function serialize(node) {
  if (typeof node === "string") return escapeHtml(node);
  if (node.text !== undefined) return escapeHtml(node.text);

  const attributes = Object.entries(node.attrs)
    .map(([name, value]) => ` ${name}="${escapeHtml(value)}"`)
    .join("");
  const opening = `<${node.tag}${attributes}`;

  if (["meta", "link", "input"].includes(node.tag)) return `${opening} />`;
  return `${opening}>${node.children.map(serialize).join("")}</${node.tag}>`;
}

const A = (href, label, attrs = {}) =>
  el("a", { href, ...attrs }, text(label));
const P = value => el("p", {}, text(value));
const PRE = value => el("div", { class: "highlight-default notranslate" },
  el("div", {}, el("pre", {}, text(value))));
const LINK = (href, label, title, attrs = {}) =>
  el("a", { class: "reference external", href, ...attrs }, text(label));

function tocList(items, current = false) {
  return el("ul", current ? { class: "current" } : {},
    ...items.map(item => el("li", {
      class: item.current ? "toctree-l1 current" : "toctree-l1"
    }, A(item.href, item.label, {
      class: item.current ? "current reference internal" : "reference internal"
    }))));
}

const sections = [
  ["Installing Eggdrop", [
    ["../install/readme.html", "README"],
    ["../install/install.html", "Installing Eggdrop"],
    ["../install/upgrading.html", "Upgrading Eggdrop"]
  ]],
  ["Using Eggdrop", [
    ["../using/features.html", "Eggdrop Features"],
    ["../using/core.html", "Eggdrop Core Settings"],
    ["../using/partyline.html", "The Party Line"],
    ["../using/autoscripts.html", "Eggdrop Autoscripts"],
    ["../using/users.html", "Users and Flags"],
    ["../using/bans.html", "Bans, Invites, and Exempts"],
    ["../using/botnet.html", "Botnet Sharing and Linking"],
    ["../using/ipv6.html", "IPv6 support"],
    ["../using/tls.html", "TLS support"],
    ["../using/ircv3.html", "IRCv3 support"],
    ["../using/accounts.html", "Account tracking in Eggdrop"],
    ["../using/pbkdf2info.html", "Encryption/Hashing"],
    ["../using/python.html", "Using the Python Module"],
    ["../using/twitchinfo.html", "Twitch"],
    ["../using/tricks.html", "Advanced Tips"],
    ["../using/text-sub.html", "Textfile Substitutions"],
    ["../using/tcl-commands.html", "Eggdrop Tcl Commands"],
    ["../using/twitch-tcl-commands.html", "Eggdrop Twitch Tcl Commands"],
    ["../using/patch.html", "Patching Eggdrop"]
  ]],
  ["Tutorials", [
    ["setup.html", "Setting Up Eggdrop"],
    ["firststeps.html", "Common First Steps"],
    ["tlssetup.html", "Enabling TLS Security on Eggdrop"],
    ["userfilesharing.html", "Sharing Userfiles"],
    ["#", "Writing an Eggdrop Tcl Script", true],
    ["module.html", "Writing a Basic Eggdrop Module"]
  ]],
  ["Eggdrop Modules", [
    ["../modules/index.html", "Eggdrop Module Information"],
    ["../modules/included.html", "Modules included with Eggdrop"],
    ["../modules/writing.html", "How to Write an Eggdrop Module"],
    ["../modules/internals.html", "Eggdrop Bind Internals"]
  ]],
  ["About Eggdrop", [
    ["../about/about.html", "About Eggdrop"],
    ["../about/legal.html", "Boring legal stuff"]
  ]]
];

function sidebarSection(title, items) {
  return [
    el("p", { class: "caption", role: "heading" },
      el("span", { class: "caption-text" }, text(title))),
    tocList(items.map(([href, label, current]) => ({ href, label, current })), title === "Tutorials")
  ];
}

const greetingScript = `# GreetScript.tcl
# Version: 1.0
# Author: Geo <geo@eggheads.org>
#
# Description:
# A simple script that greets users as they join a channel
#
### Config Section ###
# How would you like the bot to gree users?
# 0 - via public message to channel
# 1 - via private message
set pmsg 0
# What message would you like to send to users when they join?
set greetmsg "Hi! Welcome to the channel!"
### DO NOT EDIT BELOW HERE UNLESS YOU KNOW WHAT YOU ARE DOING! ###

bind join - * greet

proc greet {nick uhost hand chan} {
  global pmsg
  global greetmsg
  if {$pmsg} {
    putserv "PRIVMSG $nick :$greetmsg"
  } else {
    putserv "PRIVMSG $chan :$greetmsg"
  }
}

putlog "greetscript.tcl v1.0 by Geo"`;

const document = el("html", { lang: "en", "data-content_root": "../" },
  el("head", {},
    el("meta", { charset: "utf-8" }),
    el("meta", { name: "viewport", content: "width=device-width, initial-scale=1.0" }),
    el("meta", { name: "viewport", content: "width=device-width, initial-scale=1" }),
    el("title", {}, text("Writing an Eggdrop Tcl Script — Eggdrop 1.10.1rc2 documentation")),
    el("link", { rel: "stylesheet", type: "text/css", href: "../_static/pygments.css?v=03e43079" }),
    el("link", { rel: "stylesheet", type: "text/css", href: "../_static/eggdrop.css?v=ab48a1b6" }),
    el("script", { src: "../_static/documentation_options.js?v=290de6c6" }),
    el("script", { src: "../_static/doctools.js?v=9bcbadda" }),
    el("script", { src: "../_static/sphinx_highlight.js?v=dc90522c" }),
    el("link", { rel: "search", title: "Search", href: "../search.html" }),
    el("link", { rel: "next", title: "Writing a Basic Eggdrop Module", href: "module.html" }),
    el("link", { rel: "prev", title: "Sharing Userfiles", href: "userfilesharing.html" })
  ),
  el("body", {},
    el("div", { class: "header-wrapper", role: "banner" },
      el("div", { class: "header" },
        el("div", { class: "headertitle" },
          A("../index.html", "Eggdrop 1.10.1rc2 documentation")),
        el("div", { class: "rel", role: "navigation", "aria-label": "related navigation" },
          A("userfilesharing.html", "previous", { title: "Sharing Userfiles", accesskey: "P" }),
          text(" | "),
          A("module.html", "next", { title: "Writing a Basic Eggdrop Module", accesskey: "N" })
        )
      )
    ),
    el("div", { class: "content-wrapper" },
      el("div", { class: "content" },
        el("div", { class: "sidebar" },
          ...sections.flatMap(([title, items]) => sidebarSection(title, items)),
          el("div", { role: "search" },
            el("h3", { style: "margin-top: 1.5em;" }, text("Search")),
            el("form", { class: "search", action: "../search.html", method: "get" },
              el("input", { type: "text", name: "q" }),
              el("input", { type: "submit", value: "Go" })
            )
          )
        ),
        el("div", { class: "document" },
          el("div", { class: "documentwrapper" },
            el("div", { class: "bodywrapper" },
              el("div", { class: "body", role: "main" },
                el("section", { id: "writing-an-eggdrop-tcl-script" },
                  el("h1", {},
                    text("Writing an Eggdrop Tcl Script"),
                    A("#", "¶", {
                      class: "headerlink",
                      title: "Link to this heading",
                      "aria-hidden": "true"
                    })
                  ),
                  P("So you want to write an Eggdrop Tcl script, but you don’t really know where to begin. This file will give you a very basic idea about what Eggdrop scripting is like, using a very simple script that may help you get started with your own scripts."),
                  P("This guide assumes you know a bit about Eggdrops and IRC. You should have already installed Eggdrop. The bot should not be on any important or busy channels (development bots can be annoying if your script has bugs). If you plan on doing a lot of development, enable the .tcl and .set commands, and make sure nobody else has access to your bot. The .tcl and .set commands are helpful in debugging and testing your code."),
                  el("p", {},
                    text("First, read through the script. Very few commands are listed here intentionally, but as you want to develop more advanced scripts, you will definitely want to get familiar with the "),
                    LINK("https://www.tcl.tk/man/tcl8.6/TclCmd/contents.htm", "core Tcl language commands"),
                    text(", especially the string- and list-related commands, as well as Eggdrop’s own library of custom Tcl commands, located in "),
                    LINK("https://docs.eggheads.org/using/tcl-commands.html", "tcl-commands.doc")
                  ),
                  P("If you have the .tcl command enabled, you can load a script by typing ‘.tcl source script/file.tcl’ to load it. Otherwise, add it to your config file like normal (examples to do so are at the bottom of the config file) and ‘.rehash’ or ‘.restart’ your bot."),
                  P("Let’s look at a very basic example script that greets users as they join a channel:"),
                  PRE(greetingScript),
                  P("Whew! There’s a lot going on here. You’ll generally see scripts broken into a few key parts- the header, the config section, and the code section. Ok, let’s go over this piece by piece. First, the header of the script:"),
                  PRE(`# GreetScript.tcl
# Version: 1.0
# Author: Geo <geo@eggheads.org> or #eggdrop on Libera
#
# Description:
# A simple script that greets users as they join a channel`),
                  P("Any line prefixed by a # means it is comment, and thus ignored. You can type whatever you want, and it won’t matter. When writing scripts (especially if you want to give them to other people, it is good to use comments in the code to show what you’re doing. Here though, we use it to describe what the script is and, most importantly, who wrote it! Let’s give credit where credit is due, right? You may want to give users a way to contact you as well."),
                  P("Next, let’s look at the configuration section:"),
                  PRE(`### Config Section ###
# How would you like the bot to gree users?
# 0 - via public message to channel
# 1 - via private message
set pmsg 0
# What message would you like to send to users when they join?
set greetmsg "Hi! Welcome to the channel!"
### DO NOT EDIT BELOW HERE UNLESS YOU KNOW WHAT YOU ARE DOING! ###`),
                  P("To make scripts easy to use, you’ll want to have a section that allows users to easily change the way the script operates, without having to edit the script itself. Here, we have two settings: one that controls which method the Eggdrop uses to greet a user, and a second with the message to greet the user with. Sure, we could hard-code that into the code section below, but in larger scripts that makes things harder to find, and also forces you to potentially have to make the same change multiple times in code. Why not make it simple and do it once, up top? Notice the settings do not have #s in front of them- they are variables that will be used by the script later on. And of course, the standard ominous warning not to change anything below!"),
                  P("Now, let’s look start to dissect the actual code!:"),
                  PRE("bind join - * greet"),
                  el("p", {},
                    text("This is a bind. This sets up an action that Eggdrop will react to. You can read "),
                    LINK("https://docs.eggheads.org/using/tcl-commands.html", "all the binds that Eggdrop uses here."),
                    text(" Generally, we like to place all binds towards the top of the script so that they are together and easy to find. Now, let’s look at documentation of the bind join together.")
                  ),
                  el("table", { class: "docutils align-default" },
                    el("thead", {},
                      el("tr", { class: "row-odd" },
                        el("th", { class: "head", colspan: "2" }, P("bind JOIN"))
                      )
                    ),
                    el("tbody", {},
                      el("tr", { class: "row-even" },
                        el("td", { colspan: "2" }, P("bind join <flags> <mask> <proc>"))
                      ),
                      el("tr", { class: "row-odd" },
                        el("td", { colspan: "2" }, P("procname <nick> <user@host> <handle> <channel>"))
                      ),
                      el("tr", { class: "row-even" },
                        el("td", { colspan: "2" },
                          el("p", {},
                            text("Description: triggered by someone joining the channel. The mask in the bind is matched against “#channel "),
                            LINK("mailto:nick!user@host", "nick!user@host"),
                            text("” and can contain wildcards.")
                          )
                        )
                      )
                    )
                  ),
                  el("p", {},
                    text("So here, we can start to match the bind listed in the code to how it is described in the documentation. The first term after the bind command is ‘join’, showing that it is a join bind, which means the action we define here will take place each time a user joins a channel. The next term is ‘mask’, and it says it is in the form “#channel "),
                    LINK("mailto:nick!user@host", "nick!user@host"),
                    text("”. This is where we can start to refine exactly when this bind is triggered. If we want it to work for every person joining every channel Eggdrop is on, then a simple ‘*’ will suffice here- that will match everything. If we wanted this bind to only work in #foo, then the mask would be “#foo *”. If we wanted to greet users on every channel, but only those who are on AOL, the mask would be “* "),
                    LINK("mailto:*!*%@*.aol.com", "*!*@*.aol.com"),
                    text("”. Finally the ‘proc’ argument is the name of the Tcl proc we want to call, where the code that actually does stuff is located.")
                  ),
                  P("So to sum up this line from the example script: When a user joins on any channel and with any hostmask, run the code located in proc ‘greet’."),
                  P("Now that we told the Eggdrop what action to look for, we need to tell it what to do when that action occurs!:"),
                  PRE("proc greet {nick uhost hand chan} {"),
                  el("p", {},
                    text("This is how we declare a Tcl proc. As we said above, this is where the magic happens. To set up the proc (this will look differently for different binds), lets refer back to the bind JOIN documentation. The second line shows "),
                    el("code", { class: "docutils literal notranslate" }, el("span", { class: "pre" }, text("procname <nick> <user@host> <handle> <channel>"))),
                    text(". Eggdrop does a lot of stuff in the background when a bind is triggered, and this is telling you how Eggdrop will present that information to you. Here, Eggdrop is telling you it is going to pass the proc you created four variables: One that contains the nickname of the person who triggered the bind (in this case, the user who joined), the "),
                    LINK("mailto:user@host", "user@host"),
                    text(" of that user, the handle of that user (if the user has one on the bot), and the channel that the bind was triggered on.")
                  ),
                  el("p", {},
                    text("So let’s say someone with the nickname Geo with a hostmask of "),
                    LINK("mailto:awesome@aol.com", "awesome@aol.com"),
                    text(" joined #sexystuff and that person is not added to the bot as a user. Eggdrop will pass 4 values to the variables you set up in that proc: The first variable will get the value “Geo”, the second “"),
                    LINK("mailto:awesome@aol.com", "awesome@aol.com"),
                    text("”, the third “*”, and the fourth “#sexystuff”. (That third value was a trick, we didn’t talk about that- if the user is not added to the bot, handle will get a “*” as a value). Now, let’s use those variables!:")
                  ),
                  PRE("global pmsg\nglobal greetmsg"),
                  P("This is a simple one- because we’re using variables declared in the main body of the script (remember way up top?), we have to tell this proc to use that variable, not not create a new local variable for this proc."),
                  P("And finally, let’s actually send a message to the user:"),
                  PRE(`if {pmsg}
  putserv "PRIVMSG $nick :$greetmsg"
} else {
  putserv "PRIVMSG $chan :$greetmsg"
}`),
                  P("Here, we’re going to check if pmsg is true (any value that is not 0) and, if yes, send a private message to the user. If pmsg is not true (it is 0), then we will send the message to the channel. You can see that the first putserv message sends a PRIVMSG message to $nick - this is the nickname of the user that joined, and that Eggdrop stored for us in the first variable of the proc, which we called ‘nick’. The second putserv message will send a PRIVMSG message to the $chan - this is the channel the user joined, and that Eggdrop stored for us in the fourth variable of the proc, which we called ‘chan’."),
                  P("And finally: get the credit you deserve when the script loads!:"),
                  PRE('putlog "greetscript.tcl v1.0 by Geo"'),
                  P("Like your variables at the top of the script, this line is not inside a Tcl proc and will execute when the script is loaded. You can put this or any other initialization code you want to run."),
                  P("And there you have it- your first script! Take this, modify it and experiment. A few challenges for you:"),
                  el("ul", { class: "simple" },
                    ...[
                      "How can you configure which channel it should run on, without hard-coding it into the bind? (Maybe with a variable…)",
                      "How can you configure it to only message a user with the nickname “FancyPants”? (Sounds like something a bind could handle)",
                      "How can you delay the message from sending by 5 seconds? (Hint: utimer)",
                      "How can you send different messages to different channels? (A new setting may be in order…)",
                      "How can you get the bot to not greet itself when it joins the channel? (Eggdrop stores its own nickname in a variable called $botnick)",
                      "How can you add the person joining the channel’s nickname to the greet message? (You can put variables inside variables…)"
                    ].map(item => el("li", {}, P(item)))
                  ),
                  P("If you want to try these out, join #eggdrop on Libera and check your answers (and remember, there are dozens of ways to do this, so a) don’t be defensive of your choices, and b) take others’ answers with a grain of salt!)"),
                  P("Copyright (C) 2003 - 2025 Eggheads Development Team")
                ),
                el("div", { class: "clearer" })
              )
            )
          )
        ),
        el("div", { class: "clearer" })
      )
    ),
    el("div", { class: "footer-wrapper" },
      el("div", { class: "footer" },
        el("div", { class: "left" },
          el("div", { role: "navigation", "aria-label": "related navigaton" },
            A("userfilesharing.html", "previous", { title: "Sharing Userfiles" }),
            text(" | "),
            A("module.html", "next", { title: "Writing a Basic Eggdrop Module" })
          ),
          el("div", { role: "note", "aria-label": "source link" })
        ),
        el("div", { class: "right" },
          el("div", { class: "footer", role: "contentinfo" },
            text("© Copyright 2025, Eggheads. Last updated on Aug 15, 2025. Created using "),
            A("https://www.sphinx-doc.org/", "Sphinx"),
            text(" 8.2.3.")
          )
        ),
        el("div", { class: "clearer" })
      )
    )
  )
);

const outputPath = process.argv[2];
if (!outputPath) {
  console.error("Usage: node firstscript.js <output-file>");
  process.exit(1);
}

const html = "<!DOCTYPE html>\n" + serialize(document) + "\n";
fs.writeFileSync(outputPath, html, "utf8");
