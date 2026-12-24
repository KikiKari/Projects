// abstraction-provenance: {"artifact_sha256": "e0469d6bd505732d1d861b339fb3c36064e9cf692f17cdf8e97f88a4d3006a97", "source_sha256": "e48c1623d8fdce193daf72caa7d76d4da5acf28c8842186c21c07f8cfddb5613", "target_language": "go"}
// index.html — portiert nach go
// Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/eggdrop/index.html
// auch in: OpenClaw@gateway2:skills/scripting-utils/references/eggdrop/index.html
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"fmt"
	"html"
	"os"
	"strings"
)

type Node struct {
	tag      string
	text     string
	attrs    [][2]string
	children []*Node
}

func text(value string) *Node {
	return &Node{tag: "#text", text: value}
}

func element(tag string, attrs [][2]string, children ...*Node) *Node {
	return &Node{tag: tag, attrs: attrs, children: children}
}

func attr(values ...string) [][2]string {
	result := make([][2]string, 0, len(values)/2)
	for i := 0; i+1 < len(values); i += 2 {
		result = append(result, [2]string{values[i], values[i+1]})
	}
	return result
}

func e(tag string, children ...*Node) *Node {
	return element(tag, nil, children...)
}

func ea(tag string, attrs [][2]string, children ...*Node) *Node {
	return element(tag, attrs, children...)
}

var voidElements = map[string]bool{
	"area": true, "base": true, "br": true, "col": true, "embed": true,
	"hr": true, "img": true, "input": true, "link": true, "meta": true,
	"param": true, "source": true, "track": true, "wbr": true,
}

func render(b *strings.Builder, n *Node) {
	if n.tag == "#text" {
		b.WriteString(html.EscapeString(n.text))
		return
	}
	b.WriteByte('<')
	b.WriteString(n.tag)
	for _, pair := range n.attrs {
		b.WriteByte(' ')
		b.WriteString(pair[0])
		b.WriteString(`="`)
		b.WriteString(html.EscapeString(pair[1]))
		b.WriteByte('"')
	}
	b.WriteByte('>')
	if voidElements[n.tag] {
		return
	}
	for _, child := range n.children {
		render(b, child)
	}
	b.WriteString("</")
	b.WriteString(n.tag)
	b.WriteByte('>')
}

type Page struct {
	title string
	href  string
	subs  []string
}

type Category struct {
	title string
	pages []Page
}

func page(title, href string, subs ...string) Page {
	return Page{title: title, href: href, subs: subs}
}

func heading(level int, id, title string) *Node {
	return ea(fmt.Sprintf("h%d", level), nil,
		text(title),
		ea("a", attr("class", "headerlink", "href", "#"+id, "title", "Link to this heading"), text("¶")),
	)
}

func pageLink(p Page, class string) *Node {
	return ea("a", attr("class", class, "href", p.href), text(p.title))
}

func listForPages(pages []Page, includeSubs bool) *Node {
	items := make([]*Node, 0, len(pages))
	for _, p := range pages {
		children := []*Node{pageLink(p, "reference internal")}
		if includeSubs && len(p.subs) > 0 {
			subItems := make([]*Node, 0, len(p.subs))
			for _, value := range p.subs {
				parts := strings.SplitN(value, "|", 2)
				title := parts[0]
				href := p.href
				if len(parts) == 2 {
					href += "#" + parts[1]
				}
				subItems = append(subItems, e("li",
					ea("a", attr("class", "reference internal", "href", href), text(title)),
				))
			}
			children = append(children, e("ul", subItems...))
		}
		items = append(items, ea("li", attr("class", "toctree-l1"), children...))
	}
	return e("ul", items...)
}

func caption(title string) *Node {
	return ea("p", attr("class", "caption", "role", "heading"),
		e("span", text(title)),
	)
}

func categories() []Category {
	return []Category{
		{
			title: "Installing Eggdrop",
			pages: []Page{
				page("README", "install/readme.html",
					"Notice|notice", "What is Eggdrop?|what-is-eggdrop", "How to Get Eggdrop|how-to-get-eggdrop",
					"System Pre-Requisites|system-pre-requisites", "Minimum Requirements|minimum-requirements",
					"Quick Startup|quick-startup", "Upgrading|upgrading", "Command Line|command-line",
					"Auto-starting Eggdrop|auto-starting-eggdrop", "Documentation|documentation", "Obtaining Help|obtaining-help",
				),
				page("Installing Eggdrop", "install/install.html",
					"Quick Startup|quick-startup", "Cygwin Requirements (Windows)|cygwin-requirements-windows", "Modules|modules",
				),
				page("Upgrading Eggdrop", "install/upgrading.html",
					"How to Upgrade|how-to-upgrade", "Must-read changes for Eggdrop v1.10|must-read-changes-for-eggdrop-v1-10",
				),
			},
		},
		{
			title: "Using Eggdrop",
			pages: []Page{
				page("Eggdrop Features", "using/features.html"),
				page("Eggdrop Core Settings", "using/core.html",
					"Executable Path|executable-path", "Basic Settings|basic-settings", "Log Files|log-files",
					"Console Settings|console-settings", "File and Directory Settings|file-and-directory-settings",
					"Botnet/Dcc/Telnet Settings|botnet-dcc-telnet-settings", "Advanced Settings|advanced-settings",
					"SSL Settings|ssl-settings", "Modules|modules", "Scripts|scripts",
				),
				page("The Party Line", "using/partyline.html"),
				page("Eggdrop Autoscripts", "using/autoscripts.html",
					"Autoscripts usage|autoscripts-usage", "Autoscripts File Structure|autoscripts-file-structure",
					"Development hints|development-hints", "Tcl Commands|tcl-commands",
				),
				page("Users and Flags", "using/users.html"),
				page("Bans, Invites, and Exempts", "using/bans.html"),
				page("Botnet Sharing and Linking", "using/botnet.html",
					"What is a botnet?|what-is-a-botnet", "Terms|terms", "Example bottrees|example-bottrees",
					"Bot Flags|bot-flags", "Adding and linking bots|adding-and-linking-bots", "Using botflags|using-botflags",
					"Making bots share user records|making-bots-share-user-records",
					"Using certificates to authenticate Eggdrops|using-certificates-to-authenticate-eggdrops",
				),
				page("IPv6 support", "using/ipv6.html",
					"About|about", "Installation|installation", "Usage|usage", "CTCP CHAT/CHAT4/CHAT6|ctcp-chat-chat4-chat6", "Settings|settings",
				),
				page("TLS support", "using/tls.html",
					"About|about", "Installation|installation", "Usage|usage",
					"Keys, certificates and authentication|keys-certificates-and-authentication", "SSL/TLS Settings|ssl-tls-settings",
				),
				page("IRCv3 support", "using/ircv3.html",
					"About|about", "Usage|usage", "Supported CAP capabilities|supported-cap-capabilities", "Errata|errata",
				),
				page("Account tracking in Eggdrop", "using/accounts.html",
					"Required Server Capabilities|required-server-capabilities", "Enabling Eggdrop Account Tracking|enabling-eggdrop-account-tracking",
					"Checking Account-tracking Status|checking-account-tracking-status",
					"Determining if a Server Supports Account Capabilities|determining-if-a-server-supports-account-capabilities",
					"Best-Effort Account Tracking|best-effort-account-tracking", "Using Accounts with Tcl Scripts|using-accounts-with-tcl-scripts",
				),
				page("Encryption/Hashing", "using/pbkdf2info.html",
					"Background|background", "Usage|usage", "Tcl Interface|tcl-interface",
				),
				page("Using the Python Module", "using/python.html",
					"System Requirements|system-requirements", "Loading Python|loading-python",
					"Reloading Python Scripts|reloading-python-scripts", "Multithreading and async|multithreading-and-async",
					"Eggdrop Python Commands|eggdrop-python-commands", "Writing an Eggdrop Python script|writing-an-eggdrop-python-script",
				),
				page("Twitch", "using/twitchinfo.html",
					"Disclaimer|disclaimer", "Registering with Twitch|registering-with-twitch", "Editing the config file|editing-the-config-file",
					"Twitch web UI functions|twitch-web-ui-functions", "Twitch IRC limitations|twitch-irc-limitations",
				),
				page("Advanced Tips", "using/tricks.html",
					"Renaming commands|renaming-commands", "Keeping Logs|keeping-logs", "Self-logging|self-logging",
					"Modifying Default Strings|modifying-default-strings", "Modularizing Your Config File|modularizing-your-config-file",
					"Variables in Your Config|variables-in-your-config",
				),
				page("Textfile Substitutions", "using/text-sub.html"),
				page("Eggdrop Tcl Commands", "using/tcl-commands.html",
					"Output Commands|output-commands", "User Record Manipulation Commands|user-record-manipulation-commands",
					"Channel Commands|channel-commands", "DCC Commands|dcc-commands", "Notes Module|notes-module",
					"Assoc Module|assoc-module", "Compress Module|compress-module", "Filesys Module|filesys-module",
					"PBKDF2 Module|pbkdf2-module", "Miscellaneous Commands|miscellaneous-commands",
					"Global Variables|global-variables", "Binds|binds", "Control Procedures|control-procedures",
					"TCP Connections|tcp-connections", "Match Characters|match-characters",
				),
				page("Eggdrop Twitch Tcl Commands", "using/twitch-tcl-commands.html", "Commands|commands", "Binds|binds"),
				page("Patching Eggdrop", "using/patch.html", "Submitting a patch via GitHub|submitting-a-patch-via-github"),
			},
		},
		{
			title: "Tutorials",
			pages: []Page{
				page("Setting Up Eggdrop", "tutorials/setup.html",
					"Prerequisites|prerequisites", "The super-short version|the-super-short-version", "Getting the source|getting-the-source",
					"Installation|installation", "Configuration|configuration", "Starting the Eggdrop|starting-the-eggdrop",
				),
				page("Common First Steps", "tutorials/firststeps.html",
					"Log on to the partyline|log-on-to-the-partyline", "Common first steps|id1",
					"Automatically restarting an Eggdrop|automatically-restarting-an-eggdrop",
					"Authenticating with NickServ|authenticating-with-nickserv", "Setting up SASL authentication|setting-up-sasl-authentication",
				),
				page("Enabling TLS Security on Eggdrop", "tutorials/tlssetup.html",
					"Pre-requisites|pre-requisites", "Connecting to a TLS-enabled IRC server|connecting-to-a-tls-enabled-irc-server",
					"Protecting Botnet Communications|protecting-botnet-communications", "Additional Information|additional-information",
				),
				page("Sharing Userfiles", "tutorials/userfilesharing.html",
					"How to share userfiles- the super-short version|how-to-share-userfiles-the-super-short-version",
					"Explaining the Linking/Sharing Process|explaining-the-linking-sharing-process",
				),
				page("Writing an Eggdrop Tcl Script", "tutorials/firstscript.html"),
				page("Writing a Basic Eggdrop Module", "tutorials/module.html",
					"Module Header|module-header", "Required Code|required-code", "Adding a Partyline Command|adding-a-partyline-command",
					"Adding a Tcl Command|adding-a-tcl-command", "Adding a Tcl Bind|adding-a-tcl-bind",
				),
			},
		},
		{
			title: "Eggdrop Modules",
			pages: []Page{
				page("Eggdrop Module Information", "modules/index.html",
					"What are modules?|what-are-modules", "How to install a module|how-to-install-a-module",
					"Can I compile Eggdrop without dynamic modules? (Static compile)|can-i-compile-eggdrop-without-dynamic-modules-static-compile",
				),
				page("Modules included with Eggdrop", "modules/included.html",
					"Assoc Module|modules/mod/assoc.html", "Blowfish Module|modules/mod/blowfish.html",
					"Channels Module|modules/mod/channels.html", "Compress Module|modules/mod/compress.html",
					"Console Module|modules/mod/console.html", "CTCP Module|modules/mod/ctcp.html", "DNS Module|modules/mod/dns.html",
					"Filesys Module|modules/mod/filesys.html", "Ident Module|modules/mod/ident.html", "IRC Module|modules/mod/irc.html",
					"Notes Module|modules/mod/notes.html", "PBKDF2 Module|modules/mod/pbkdf2.html",
					"Python Module|modules/mod/python.html", "Seen Module|modules/mod/seen.html", "Server Module|modules/mod/server.html",
					"Share Module|modules/mod/share.html", "Transfer Module|modules/mod/transfer.html",
					"Twitch Module|modules/mod/twitch.html", "Woobie Module|modules/mod/woobie.html", "Uptime Module|modules/mod/uptime.html",
				),
				page("How to Write an Eggdrop Module", "modules/writing.html",
					"Module requirements|module-requirements", "What to do with a module?|what-to-do-with-a-module",
				),
				page("Eggdrop Bind Internals", "modules/internals.html",
					"General Workflow To Create a New Bind|general-workflow-to-create-a-new-bind",
					"Adding a New Bind Type to the Bind Table|adding-a-new-bind-type-to-the-bind-table",
					"Adding Bind Functionality|adding-bind-functionality", "Using the Bind in Tcl|using-the-bind-in-tcl",
					"Triggering any Bind|triggering-any-bind", "C Binding|c-binding", "C Handler|c-handler", "Summary|summary",
				),
			},
		},
		{
			title: "About Eggdrop",
			pages: []Page{
				page("About Eggdrop", "about/about.html"),
				page("Boring legal stuff", "about/legal.html"),
			},
		},
	}
}

func sidebar(categories []Category) *Node {
	children := []*Node{e("h3", text("Table of Contents"))}
	for _, category := range categories {
		children = append(children, caption(category.title), listForPages(category.pages, false))
	}
	children = append(children,
		ea("div", attr("role", "search"),
			e("h3", ea("style", nil, text("margin-top: 1.5em;"))),
			ea("form", attr("class", "search", "action", "search.html", "method", "get"),
				ea("input", attr("type", "text", "name", "q")),
				ea("input", attr("type", "submit", "value", "Go")),
			),
		),
	)
	return ea("div", attr("class", "sidebar"), children...)
}

func mainContent(categories []Category) *Node {
	featureList := e("ul",
		ea("li", attr("class", ""), e("p", pageExternal("using/users.html", "Channel Management"))),
		ea("li", attr("class", ""), e("p", text("Running Tcl Scripts"))),
		ea("li", attr("class", ""), e("p", pageExternal("using/ircv3.html", "Integration of the most current IRCv3 capabilities"))),
		ea("li", attr("class", ""), e("p", pageExternal("using/botnet.html", "The ability to link multiple Eggdrops together and share userfiles"))),
		ea("li", attr("class", ""), e("p", pageExternal("using/tls.html", "TLS Support"))),
		ea("li", attr("class", ""), e("p", pageExternal("using/ipv6.html", "IPv6 Support"))),
		ea("li", attr("class", ""), e("p", pageExternal("using/twitchinfo.html", "Twitch Support"))),
		ea("li", attr("class", ""), e("p", text("… and much much more!"))),
	)
	featureList.attrs = attr("class", "simple")

	intro := e("section",
		heading(1, "eggdrop-an-open-source-irc-bot", "Eggdrop, an open source IRC bot"),
		e("p", text("Eggdrop is a free, open source software program built to assist in managing an IRC channel. It is the world’s oldest actively-maintained IRC bot and was designed to be easily used and expanded on via it’s ability to run Tcl scripts. Eggdrop can join IRC channels and perorm automated tasks such as protecting the channel from abuse, assisting users obtain their op/voice status, provide information and greetings, host games, etc.")),
		e("section",
			heading(2, "some-things-you-can-do-with-eggdrop", "Some things you can do with Eggdrop"),
			e("p", text("Eggdrop has a large number of features, such as:")),
			featureList,
		),
		e("section",
			heading(2, "how-to-get-eggdrop", "How to get Eggdrop"),
			e("p",
				text("The Eggdrop project source code is hosted at "),
				pageExternal("https://github.com/eggheads/eggdrop", "https://github.com/eggheads/eggdrop"),
				text(". You can clone it via git, or alternatively a copy of the current stable snapshot is located at "),
				pageExternal("https://geteggdrop.com", "https://geteggdrop.com"),
				text(". Additional information can be found on the official Eggdrop webpage at "),
				pageExternal("https://www.eggheads.org", "https://www.eggheads.org"),
				text(". For more information, see "),
				pageExternal("install/install.html", "Installing Eggdrop"),
			),
		),
		e("section",
			heading(2, "how-to-install-eggdrop", "How to install Eggdrop"),
			e("section",
				heading(3, "installation-pre-requisites", "Installation Pre-requisites"),
				e("p", text("Eggdrop requires Tcl (and its development header files) to be present on the system it is compiled on. It is also strongly encouraged to install openssl (and its development header files) to enable TLS-protected network communication.")),
			),
			e("section",
				heading(3, "installation", "Installation"),
				e("p", text("A guide to quickly installing Eggdrop can be found here.")),
			),
		),
		e("section",
			heading(2, "where-to-find-more-help", "Where to find more help"),
			e("p", text("The Eggheads development team can be found lurking on #eggdrop on the Libera network (irc.libera.chat).")),
		),
	)

	for _, category := range categories {
		intro.children = append(intro.children,
			ea("div", attr("class", "toctree-wrapper compound"),
				caption(category.title),
				listForPages(category.pages, true),
			),
		)
	}
	return intro
}

func pageExternal(href, title string) *Node {
	return ea("a", attr("class", "reference external", "href", href), text(title))
}

func document() *Node {
	categories := categories()
	head := e("head",
		ea("meta", attr("charset", "utf-8")),
		ea("meta", attr("name", "viewport", "content", "width=device-width, initial-scale=1.0")),
		ea("meta", attr("name", "viewport", "content", "width=device-width, initial-scale=1")),
		e("title", text("Eggdrop, an open source IRC bot — Eggdrop 1.10.1 documentation")),
		ea("link", attr("rel", "stylesheet", "type", "text/css", "href", "_static/pygments.css?v=03e43079")),
		ea("link", attr("rel", "stylesheet", "type", "text/css", "href", "_static/eggdrop.css?v=ab48a1b6")),
		ea("script", attr("src", "_static/documentation_options.js?v=290de6c6")),
		ea("script", attr("src", "_static/doctools.js?v=9bcbadda")),
		ea("script", attr("src", "_static/sphinx_highlight.js?v=dc90522c")),
		ea("link", attr("rel", "search", "title", "Search", "href", "search.html")),
		ea("link", attr("rel", "next", "title", "README", "href", "install/readme.html")),
	)

	header := ea("div", attr("class", "header-wrapper", "role", "banner"),
		ea("div", attr("class", "header"),
			ea("div", attr("class", "headertitle"),
				ea("a", attr("href", "#"), text("Eggdrop 1.10.1 documentation")),
			),
			ea("div", attr("class", "rel", "role", "navigation", "aria-label", "related navigation"),
				ea("a", attr("href", "install/readme.html", "title", "README", "accesskey", "N"), text("next")),
			),
		),
	)

	content := ea("div", attr("class", "content-wrapper"),
		ea("div", attr("class", "content"),
			sidebar(categories),
			ea("div", attr("class", "document"),
				ea("div", attr("class", "documentwrapper"),
					ea("div", attr("class", "bodywrapper"),
						ea("div", attr("class", "body", "role", "main"),
							mainContent(categories),
							ea("div", attr("class", "clearer")),
						),
					),
				),
			),
			ea("div", attr("class", "clearer")),
		),
	)

	footer := ea("div", attr("class", "footer-wrapper"),
		ea("div", attr("class", "footer"),
			ea("div", attr("class", "left"),
				ea("div", attr("role", "navigation", "aria-label", "related navigaton"),
					ea("a", attr("href", "install/readme.html", "title", "README"), text("next")),
				),
				ea("div", attr("role", "note", "aria-label", "source link")),
			),
			ea("div", attr("class", "right"),
				ea("div", attr("class", "footer", "role", "contentinfo"),
					text("© Copyright 2025, Eggheads. Last updated on Aug 15, 2025. Created using "),
					pageExternal("https://www.sphinx-doc.org/", "Sphinx"),
					text(" 8.2.3."),
				),
			),
			ea("div", attr("class", "clearer")),
		),
	)

	return ea("html", attr("lang", "en", "data-content_root", "./"),
		head,
		e("body", header, content, footer),
	)
}

func main() {
	if len(os.Args) != 2 {
		fmt.Fprintln(os.Stderr, "usage: generate-index <output-file>")
		os.Exit(2)
	}

	var output strings.Builder
	output.WriteString("<!DOCTYPE html>")
	render(&output, document())

	if err := os.WriteFile(os.Args[1], []byte(output.String()), 0644); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}
