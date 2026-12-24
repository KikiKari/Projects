#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "bf3ed9208f1f42df3bca34c63e2b55a4d4182112771450d83fc7d36b8572992b", "source_sha256": "e48c1623d8fdce193daf72caa7d76d4da5acf28c8842186c21c07f8cfddb5613", "target_language": "ruby"}
# index.html — portiert nach ruby
# Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/eggdrop/index.html
# auch in: OpenClaw@gateway2:skills/scripting-utils/references/eggdrop/index.html
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

# Erzeugt die Eggdrop-Dokumentationsseite aus einer strukturierten HTML-Baumdarstellung.

require "cgi"

Node = Struct.new(:tag, :attributes, :children)

def h(tag, attributes = {}, *children)
  Node.new(tag.to_s, attributes, children.flatten)
end

def link(label, href, attributes = {})
  h("a", attributes.merge("href" => href), label)
end

def render(value)
  return CGI.escapeHTML(value) unless value.is_a?(Node)

  attributes = value.attributes.map do |key, attribute_value|
    next if attribute_value.nil? || attribute_value == false

    rendered_value = attribute_value == true ? "" : %(="#{CGI.escapeHTML(attribute_value.to_s)}")
    " #{key}#{rendered_value}"
  end.compact.join

  opening = "<#{value.tag}#{attributes}>"
  return opening if %w[meta link script input].include?(value.tag) && value.children.empty?

  "#{opening}#{value.children.map { |child| render(child) }.join}</#{value.tag}>"
end

groups = [
  ["Installing Eggdrop", [
    ["README", "install/readme.html", [
      "Notice", "What is Eggdrop?", "How to Get Eggdrop", "System Pre-Requisites",
      "Minimum Requirements", "Quick Startup", "Upgrading", "Command Line",
      "Auto-starting Eggdrop", "Documentation", "Obtaining Help"
    ]],
    ["Installing Eggdrop", "install/install.html", [
      "Quick Startup", "Cygwin Requirements (Windows)", "Modules"
    ]],
    ["Upgrading Eggdrop", "install/upgrading.html", [
      "How to Upgrade", "Must-read changes for Eggdrop v1.10"
    ]]
  ]],
  ["Using Eggdrop", [
    ["Eggdrop Features", "using/features.html", []],
    ["Eggdrop Core Settings", "using/core.html", [
      "Executable Path", "Basic Settings", "Log Files", "Console Settings",
      "File and Directory Settings", "Botnet/Dcc/Telnet Settings",
      "Advanced Settings", "SSL Settings", "Modules", "Scripts"
    ]],
    ["The Party Line", "using/partyline.html", []],
    ["Eggdrop Autoscripts", "using/autoscripts.html", [
      "Autoscripts usage", "Autoscripts File Structure", "Development hints", "Tcl Commands"
    ]],
    ["Users and Flags", "using/users.html", []],
    ["Bans, Invites, and Exempts", "using/bans.html", []],
    ["Botnet Sharing and Linking", "using/botnet.html", [
      "What is a botnet?", "Terms", "Example bottrees", "Bot Flags",
      "Adding and linking bots", "Using botflags", "Making bots share user records",
      "Using certificates to authenticate Eggdrops"
    ]],
    ["IPv6 support", "using/ipv6.html", [
      "About", "Installation", "Usage", "CTCP CHAT/CHAT4/CHAT6", "Settings"
    ]],
    ["TLS support", "using/tls.html", [
      "About", "Installation", "Usage", "Keys, certificates and authentication", "SSL/TLS Settings"
    ]],
    ["IRCv3 support", "using/ircv3.html", [
      "About", "Usage", "Supported CAP capabilities", "Errata"
    ]],
    ["Account tracking in Eggdrop", "using/accounts.html", [
      "Required Server Capabilities", "Enabling Eggdrop Account Tracking",
      "Checking Account-tracking Status", "Determining if a Server Supports Account Capabilities",
      "Best-Effort Account Tracking", "Using Accounts with Tcl Scripts"
    ]],
    ["Encryption/Hashing", "using/pbkdf2info.html", ["Background", "Usage", "Tcl Interface"]],
    ["Using the Python Module", "using/python.html", [
      "System Requirements", "Loading Python", "Reloading Python Scripts",
      "Multithreading and async", "Eggdrop Python Commands", "Writing an Eggdrop Python script"
    ]],
    ["Twitch", "using/twitchinfo.html", [
      "Disclaimer", "Registering with Twitch", "Editing the config file",
      "Twitch web UI functions", "Twitch IRC limitations"
    ]],
    ["Advanced Tips", "using/tricks.html", [
      "Renaming commands", "Keeping Logs", "Self-logging", "Modifying Default Strings",
      "Modularizing Your Config File", "Variables in Your Config"
    ]],
    ["Textfile Substitutions", "using/text-sub.html", []],
    ["Eggdrop Tcl Commands", "using/tcl-commands.html", [
      "Output Commands", "User Record Manipulation Commands", "Channel Commands",
      "DCC Commands", "Notes Module", "Assoc Module", "Compress Module", "Filesys Module",
      "PBKDF2 Module", "Miscellaneous Commands", "Global Variables", "Binds",
      "Control Procedures", "TCP Connections", "Match Characters"
    ]],
    ["Eggdrop Twitch Tcl Commands", "using/twitch-tcl-commands.html", ["Commands", "Binds"]],
    ["Patching Eggdrop", "using/patch.html", ["Submitting a patch via GitHub"]]
  ]],
  ["Tutorials", [
    ["Setting Up Eggdrop", "tutorials/setup.html", [
      "Prerequisites", "The super-short version", "Getting the source", "Installation",
      "Configuration", "Starting the Eggdrop"
    ]],
    ["Common First Steps", "tutorials/firststeps.html", [
      "Log on to the partyline", "Common first steps", "Automatically restarting an Eggdrop",
      "Authenticating with NickServ", "Setting up SASL authentication"
    ]],
    ["Enabling TLS Security on Eggdrop", "tutorials/tlssetup.html", [
      "Pre-requisites", "Connecting to a TLS-enabled IRC server",
      "Protecting Botnet Communications", "Additional Information"
    ]],
    ["Sharing Userfiles", "tutorials/userfilesharing.html", [
      "How to share userfiles- the super-short version", "Explaining the Linking/Sharing Process"
    ]],
    ["Writing an Eggdrop Tcl Script", "tutorials/firstscript.html", []],
    ["Writing a Basic Eggdrop Module", "tutorials/module.html", [
      "Module Header", "Required Code", "Adding a Partyline Command",
      "Adding a Tcl Command", "Adding a Tcl Bind"
    ]]
  ]],
  ["Eggdrop Modules", [
    ["Eggdrop Module Information", "modules/index.html", [
      "What are modules?", "How to install a module",
      "Can I compile Eggdrop without dynamic modules? (Static compile)"
    ]],
    ["Modules included with Eggdrop", "modules/included.html", [
      ["Assoc Module", "modules/mod/assoc.html"],
      ["Blowfish Module", "modules/mod/blowfish.html"],
      ["Channels Module", "modules/mod/channels.html"],
      ["Compress Module", "modules/mod/compress.html"],
      ["Console Module", "modules/mod/console.html"],
      ["CTCP Module", "modules/mod/ctcp.html"],
      ["DNS Module", "modules/mod/dns.html"],
      ["Filesys Module", "modules/mod/filesys.html"],
      ["Ident Module", "modules/mod/ident.html"],
      ["IRC Module", "modules/mod/irc.html"],
      ["Notes Module", "modules/mod/notes.html"],
      ["PBKDF2 Module", "modules/mod/pbkdf2.html"],
      ["Python Module", "modules/mod/python.html"],
      ["Seen Module", "modules/mod/seen.html"],
      ["Server Module", "modules/mod/server.html"],
      ["Share Module", "modules/mod/share.html"],
      ["Transfer Module", "modules/mod/transfer.html"],
      ["Twitch Module", "modules/mod/twitch.html"],
      ["Woobie Module", "modules/mod/woobie.html"],
      ["Uptime Module", "modules/mod/uptime.html"]
    ]],
    ["How to Write an Eggdrop Module", "modules/writing.html", [
      "Module requirements", "What to do with a module?"
    ]],
    ["Eggdrop Bind Internals", "modules/internals.html", [
      "General Workflow To Create a New Bind", "Adding a New Bind Type to the Bind Table",
      "Adding Bind Functionality", "Using the Bind in Tcl", "Triggering any Bind",
      "C Binding", "C Handler", "Summary"
    ]]
  ]],
  ["About Eggdrop", [
    ["About Eggdrop", "about/about.html", []],
    ["Boring legal stuff", "about/legal.html", []]
  ]]
]

def caption(title)
  h("p", {"class" => "caption", "role" => "heading"},
    h("span", {"class" => "caption-text"}, title))
end

def subsection_href(href, title)
  "#{href}##{title.downcase.gsub(/[^a-z0-9]+/, '-') .sub(/-\z/, '')}"
end

def toc_item(item, level = 1)
  title, href, children = item
  if href.nil?
    title, href = item
    children = []
  end

  nested_items = if children.is_a?(Array) && children.any? && children.first.is_a?(Array)
                   children.map { |child_title, child_href| [child_title, child_href, []] }
                 else
                   children.map { |child_title| [child_title, subsection_href(href, child_title), []] }
                 end

  link_node = link(title, href, {"class" => "reference internal"})
  if nested_items.empty?
    h("li", {"class" => "toctree-l#{level}"}, link_node)
  else
    h("li", {"class" => "toctree-l#{level}"}, link_node,
      h("ul", {}, *nested_items.map { |child| toc_item(child, level + 1) }))
  end
end

sidebar = h("div", {"class" => "sidebar"},
  h("h3", {}, "Table of Contents"),
  *groups.flat_map do |title, items|
    [
      caption(title),
      h("ul", {}, *items.map do |item|
        item_title, item_href = item
        h("li", {"class" => "toctree-l1"},
          link(item_title, item_href, {"class" => "reference internal"}))
      end)
    ]
  end,
  h("div", {"role" => "search"},
    h("h3", {"style" => "margin-top: 1.5em;"}, "Search"),
    h("form", {"class" => "search", "action" => "search.html", "method" => "get"},
      h("input", {"type" => "text", "name" => "q"}),
      h("input", {"type" => "submit", "value" => "Go"}))))

def compound_toc(groups)
  groups.map do |title, items|
    h("div", {"class" => "toctree-wrapper compound"},
      caption(title),
      h("ul", {}, *items.map { |item| toc_item(item) }))
  end
end

def heading(level, title, id)
  h("h#{level}", {}, title,
    link("¶", "##{id}", {"class" => "headerlink", "title" => "Link to this heading"}))
end

main_content = h("section", {"id" => "eggdrop-an-open-source-irc-bot"},
  heading(1, "Eggdrop, an open source IRC bot", "eggdrop-an-open-source-irc-bot"),
  h("p", {},
    "Eggdrop is a free, open source software program built to assist in managing an IRC channel. It is the world’s oldest actively-maintained IRC bot and was designed to be easily used and expanded on via it’s ability to run Tcl scripts. Eggdrop can join IRC channels and perorm automated tasks such as protecting the channel from abuse, assisting users obtain their op/voice status, provide information and greetings, host games, etc."),
  h("section", {"id" => "some-things-you-can-do-with-eggdrop"},
    heading(2, "Some things you can do with Eggdrop", "some-things-you-can-do-with-eggdrop"),
    h("p", {}, "Eggdrop has a large number of features, such as:"),
    h("ul", {"class" => "simple"},
      h("li", {}, h("p", {}, link("Channel Management", "using/users.html", {"class" => "reference external"}))),
      h("li", {}, h("p", {}, "Running Tcl Scripts")),
      h("li", {}, h("p", {}, link("Integration of the most current IRCv3 capabilities", "using/ircv3.html", {"class" => "reference external"}))),
      h("li", {}, h("p", {}, link("The ability to link multiple Eggdrops together and share userfiles", "using/botnet.html", {"class" => "reference external"}))),
      h("li", {}, h("p", {}, link("TLS Support", "using/tls.html", {"class" => "reference external"}))),
      h("li", {}, h("p", {}, link("IPv6 Support", "using/ipv6.html", {"class" => "reference external"}))),
      h("li", {}, h("p", {}, link("Twitch Support", "using/twitchinfo.html", {"class" => "reference external"}))),
      h("li", {}, h("p", {}, "… and much much more!")))),
  h("section", {"id" => "how-to-get-eggdrop"},
    heading(2, "How to get Eggdrop", "how-to-get-eggdrop"),
    h("p", {},
      "The Eggdrop project source code is hosted at ",
      link("https://github.com/eggheads/eggdrop", "https://github.com/eggheads/eggdrop", {"class" => "reference external"}),
      ". You can clone it via git, or alternatively a copy of the current stable snapshot is located at ",
      link("https://geteggdrop.com", "https://geteggdrop.com", {"class" => "reference external"}),
      ". Additional information can be found on the official Eggdrop webpage at ",
      link("https://www.eggheads.org", "https://www.eggheads.org", {"class" => "reference external"}),
      ". For more information, see ",
      link("Installing Eggdrop", "install/install.html", {"class" => "reference external"}))),
  h("section", {"id" => "how-to-install-eggdrop"},
    heading(2, "How to install Eggdrop", "how-to-install-eggdrop"),
    h("section", {"id" => "installation-pre-requisites"},
      heading(3, "Installation Pre-requisites", "installation-pre-requisites"),
      h("p", {},
        "Eggdrop requires Tcl (and its development header files) to be present on the system it is compiled on. It is also strongly encouraged to install openssl (and its development header files) to enable TLS-protected network communication.")),
    h("section", {"id" => "installation"},
      heading(3, "Installation", "installation"),
      h("p", {}, "A guide to quickly installing Eggdrop can be found here."))),
  h("section", {"id" => "where-to-find-more-help"},
    heading(2, "Where to find more help", "where-to-find-more-help"),
    h("p", {}, "The Eggheads development team can be found lurking on #eggdrop on the Libera network (irc.libera.chat)."),
    *compound_toc(groups)))

head = h("head", {},
  h("meta", {"charset" => "utf-8"}),
  h("meta", {"name" => "viewport", "content" => "width=device-width, initial-scale=1.0"}),
  h("meta", {"name" => "viewport", "content" => "width=device-width, initial-scale=1"}),
  h("title", {}, "Eggdrop, an open source IRC bot — Eggdrop 1.10.1 documentation"),
  h("link", {"rel" => "stylesheet", "type" => "text/css", "href" => "_static/pygments.css?v=03e43079"}),
  h("link", {"rel" => "stylesheet", "type" => "text/css", "href" => "_static/eggdrop.css?v=ab48a1b6"}),
  h("script", {"src" => "_static/documentation_options.js?v=290de6c6"}),
  h("script", {"src" => "_static/doctools.js?v=9bcbadda"}),
  h("script", {"src" => "_static/sphinx_highlight.js?v=dc90522c"}),
  h("link", {"rel" => "search", "title" => "Search", "href" => "search.html"}),
  h("link", {"rel" => "next", "title" => "README", "href" => "install/readme.html"}))

related_navigation = h("div", {"class" => "rel", "role" => "navigation", "aria-label" => "related navigation"},
  link("next", "install/readme.html", {"title" => "README", "accesskey" => "N"}))

header = h("div", {"class" => "header-wrapper", "role" => "banner"},
  h("div", {"class" => "header"},
    h("div", {"class" => "headertitle"}, link("Eggdrop 1.10.1 documentation", "#")),
    related_navigation))

document_body = h("div", {"class" => "document"},
  h("div", {"class" => "documentwrapper"},
    h("div", {"class" => "bodywrapper"},
      h("div", {"class" => "body", "role" => "main"},
        main_content,
        h("div", {"class" => "clearer"})))))

content = h("div", {"class" => "content-wrapper"},
  h("div", {"class" => "content"},
    sidebar,
    document_body,
    h("div", {"class" => "clearer"})))

footer = h("div", {"class" => "footer-wrapper"},
  h("div", {"class" => "footer"},
    h("div", {"class" => "left"},
      h("div", {"role" => "navigation", "aria-label" => "related navigaton"},
        link("next", "install/readme.html", {"title" => "README"})),
      h("div", {"role" => "note", "aria-label" => "source link"})),
    h("div", {"class" => "right"},
      h("div", {"class" => "footer", "role" => "contentinfo"},
        "© Copyright 2025, Eggheads. Last updated on Aug 15, 2025. Created using ",
        link("Sphinx", "https://www.sphinx-doc.org/"),
        " 8.2.3.")),
    h("div", {"class" => "clearer"})))

document = h("html", {"lang" => "en", "data-content_root" => "./"},
  head,
  h("body", {}, header, content, footer))

output_path = ARGV.fetch(0) do
  warn "Verwendung: #{$PROGRAM_NAME} AUSGABEDATEI"
  exit 1
end

File.write(output_path, "<!DOCTYPE html>\n#{render(document)}\n", encoding: "UTF-8")
