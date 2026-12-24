// abstraction-provenance: {"artifact_sha256": "a0490b3042b930459a3c4218e283f694a95197e27cde5f9ab282a4e44230541c", "source_sha256": "e48c1623d8fdce193daf72caa7d76d4da5acf28c8842186c21c07f8cfddb5613", "target_language": "java"}
// index.html — portiert nach java
// Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/eggdrop/index.html
// auch in: OpenClaw@gateway2:skills/scripting-utils/references/eggdrop/index.html
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

public class HtmlGenerator {
    private static final class Node {
        final String tag;
        final String text;
        final Map<String, String> attributes = new LinkedHashMap<>();
        final List<Node> children = new ArrayList<>();

        Node(String tag, String text) {
            this.tag = tag;
            this.text = text;
        }
    }

    private static Node element(String tag, String... attributes) {
        Node node = new Node(tag, null);
        for (int i = 0; i < attributes.length; i += 2) {
            node.attributes.put(attributes[i], attributes[i + 1]);
        }
        return node;
    }

    private static Node text(String value) {
        return new Node(null, value);
    }

    private static Node add(Node parent, Node child) {
        parent.children.add(child);
        return child;
    }

    private static Node addText(Node parent, String value) {
        return add(parent, text(value));
    }

    private static Node link(Node parent, String href, String label, String... attributes) {
        Node a = element("a", combine(new String[]{"href", href}, attributes));
        addText(a, label);
        return add(parent, a);
    }

    private static String[] combine(String[] first, String[] second) {
        String[] result = new String[first.length + second.length];
        System.arraycopy(first, 0, result, 0, first.length);
        System.arraycopy(second, 0, result, first.length, second.length);
        return result;
    }

    private static Node internalLink(Node parent, String href, String label) {
        return link(parent, href, label, "class", "reference internal");
    }

    private static Node caption(Node parent, String label) {
        Node p = add(parent, element("p", "class", "caption", "role", "heading"));
        Node span = add(p, element("span", "class", "caption-text"));
        addText(span, label);
        return p;
    }

    private static final class Entry {
        final String href;
        final String title;
        final String children;

        Entry(String href, String title, String children) {
            this.href = href;
            this.title = title;
            this.children = children;
        }
    }

    private static Entry[] entries(String... specifications) {
        Entry[] result = new Entry[specifications.length];
        for (int i = 0; i < specifications.length; i++) {
            String[] fields = specifications[i].split("\\|", -1);
            result[i] = new Entry(fields[0], fields[1], fields.length > 2 ? fields[2] : "");
        }
        return result;
    }

    private static void addEntryList(Node parent, Entry[] items, String levelClass) {
        Node ul = add(parent, element("ul"));
        for (Entry item : items) {
            Node li = add(ul, element("li", "class", levelClass));
            internalLink(li, item.href, item.title);
            if (!item.children.isEmpty()) {
                Node nested = add(li, element("ul"));
                for (String child : item.children.split(";")) {
                    int equals = child.indexOf('=');
                    String anchor = child.substring(0, equals);
                    String label = child.substring(equals + 1);
                    Node childLi = add(nested, element("li", "class", "toctree-l2"));
                    internalLink(childLi, item.href + "#" + anchor, label);
                }
            }
        }
    }

    private static Node tocSection(Node parent, String title, Entry[] items) {
        Node wrapper = add(parent, element("div", "class", "toctree-wrapper compound"));
        caption(wrapper, title);
        addEntryList(wrapper, items, "toctree-l1");
        return wrapper;
    }

    private static void addSidebarGroup(Node sidebar, String title, String... items) {
        caption(sidebar, title);
        Node ul = add(sidebar, element("ul"));
        for (String item : items) {
            String[] fields = item.split("\\|", 2);
            Node li = add(ul, element("li", "class", "toctree-l1"));
            internalLink(li, fields[0], fields[1]);
        }
    }

    private static String escape(String value) {
        return value.replace("&", "&amp;")
                .replace("<", "&lt;")
                .replace(">", "&gt;");
    }

    private static String escapeAttribute(String value) {
        return escape(value).replace("\"", "&quot;");
    }

    private static void serialize(Node node, StringBuilder output, int depth) {
        String indent = "  ".repeat(depth);
        if (node.tag == null) {
            output.append(indent).append(escape(node.text));
            return;
        }

        output.append(indent).append('<').append(node.tag);
        for (Map.Entry<String, String> attribute : node.attributes.entrySet()) {
            output.append(' ').append(attribute.getKey()).append("=\"")
                    .append(escapeAttribute(attribute.getValue())).append('"');
        }

        if (node.tag.equals("meta") || node.tag.equals("link") || node.tag.equals("input")) {
            output.append(" />\n");
            return;
        }

        output.append('>');
        if (node.children.isEmpty()) {
            output.append("</").append(node.tag).append(">\n");
            return;
        }

        output.append('\n');
        for (Node child : node.children) {
            serialize(child, output, depth + 1);
            if (child.tag == null) {
                output.append('\n');
            }
        }
        output.append(indent).append("</").append(node.tag).append(">\n");
    }

    private static void addParagraph(Node parent, String value) {
        Node p = add(parent, element("p"));
        addText(p, value);
    }

    private static void addArticleLink(Node parent, String href, String label) {
        link(parent, href, label, "class", "reference external");
    }

    private static Node buildDocument() {
        Node html = element("html", "lang", "en", "data-content_root", "./");
        Node head = add(html, element("head"));

        add(head, element("meta", "charset", "utf-8"));
        add(head, element("meta", "name", "viewport", "content", "width=device-width, initial-scale=1.0"));
        add(head, element("meta", "name", "viewport", "content", "width=device-width, initial-scale=1"));

        Node title = add(head, element("title"));
        addText(title, "Eggdrop, an open source IRC bot — Eggdrop 1.10.1 documentation");

        add(head, element("link", "rel", "stylesheet", "type", "text/css", "href", "_static/pygments.css?v=03e43079"));
        add(head, element("link", "rel", "stylesheet", "type", "text/css", "href", "_static/eggdrop.css?v=ab48a1b6"));
        add(head, element("script", "src", "_static/documentation_options.js?v=290de6c6"));
        add(head, element("script", "src", "_static/doctools.js?v=9bcbadda"));
        add(head, element("script", "src", "_static/sphinx_highlight.js?v=dc90522c"));
        add(head, element("link", "rel", "search", "title", "Search", "href", "search.html"));
        add(head, element("link", "rel", "next", "title", "README", "href", "install/readme.html"));

        Node body = add(html, element("body"));
        Node headerWrapper = add(body, element("div", "class", "header-wrapper", "role", "banner"));
        Node header = add(headerWrapper, element("div", "class", "header"));
        Node headerTitle = add(header, element("div", "class", "headertitle"));
        link(headerTitle, "#", "Eggdrop 1.10.1 documentation");
        Node related = add(header, element("div", "class", "rel", "role", "navigation", "aria-label", "related navigation"));
        link(related, "install/readme.html", "next", "title", "README", "accesskey", "N");

        Node contentWrapper = add(body, element("div", "class", "content-wrapper"));
        Node content = add(contentWrapper, element("div", "class", "content"));
        Node sidebar = add(content, element("div", "class", "sidebar"));
        Node sidebarHeading = add(sidebar, element("h3"));
        addText(sidebarHeading, "Table of Contents");

        addSidebarGroup(sidebar, "Installing Eggdrop",
                "install/readme.html|README",
                "install/install.html|Installing Eggdrop",
                "install/upgrading.html|Upgrading Eggdrop");

        addSidebarGroup(sidebar, "Using Eggdrop",
                "using/features.html|Eggdrop Features",
                "using/core.html|Eggdrop Core Settings",
                "using/partyline.html|The Party Line",
                "using/autoscripts.html|Eggdrop Autoscripts",
                "using/users.html|Users and Flags",
                "using/bans.html|Bans, Invites, and Exempts",
                "using/botnet.html|Botnet Sharing and Linking",
                "using/ipv6.html|IPv6 support",
                "using/tls.html|TLS support",
                "using/ircv3.html|IRCv3 support",
                "using/accounts.html|Account tracking in Eggdrop",
                "using/pbkdf2info.html|Encryption/Hashing",
                "using/python.html|Using the Python Module",
                "using/twitchinfo.html|Twitch",
                "using/tricks.html|Advanced Tips",
                "using/text-sub.html|Textfile Substitutions",
                "using/tcl-commands.html|Eggdrop Tcl Commands",
                "using/twitch-tcl-commands.html|Eggdrop Twitch Tcl Commands",
                "using/patch.html|Patching Eggdrop");

        addSidebarGroup(sidebar, "Tutorials",
                "tutorials/setup.html|Setting Up Eggdrop",
                "tutorials/firststeps.html|Common First Steps",
                "tutorials/tlssetup.html|Enabling TLS Security on Eggdrop",
                "tutorials/userfilesharing.html|Sharing Userfiles",
                "tutorials/firstscript.html|Writing an Eggdrop Tcl Script",
                "tutorials/module.html|Writing a Basic Eggdrop Module");

        addSidebarGroup(sidebar, "Eggdrop Modules",
                "modules/index.html|Eggdrop Module Information",
                "modules/included.html|Modules included with Eggdrop",
                "modules/writing.html|How to Write an Eggdrop Module",
                "modules/internals.html|Eggdrop Bind Internals");

        addSidebarGroup(sidebar, "About Eggdrop",
                "about/about.html|About Eggdrop",
                "about/legal.html|Boring legal stuff");

        Node search = add(sidebar, element("div", "role", "search"));
        Node searchHeading = add(search, element("h3", "style", "margin-top: 1.5em;"));
        addText(searchHeading, "Search");
        Node form = add(search, element("form", "class", "search", "action", "search.html", "method", "get"));
        add(form, element("input", "type", "text", "name", "q"));
        add(form, element("input", "type", "submit", "value", "Go"));

        Node document = add(content, element("div", "class", "document"));
        Node documentWrapper = add(document, element("div", "class", "documentwrapper"));
        Node bodyWrapper = add(documentWrapper, element("div", "class", "bodywrapper"));
        Node article = add(bodyWrapper, element("div", "class", "body", "role", "main"));

        Node mainSection = add(article, element("section", "id", "eggdrop-an-open-source-irc-bot"));
        Node h1 = add(mainSection, element("h1"));
        addText(h1, "Eggdrop, an open source IRC bot");
        link(h1, "#eggdrop-an-open-source-irc-bot", "¶", "class", "headerlink", "title", "Link to this heading");

        addParagraph(mainSection,
                "Eggdrop is a free, open source software program built to assist in managing an IRC channel. It is the world’s oldest actively-maintained IRC bot and was designed to be easily used and expanded on via it’s ability to run Tcl scripts. Eggdrop can join IRC channels and perorm automated tasks such as protecting the channel from abuse, assisting users obtain their op/voice status, provide information and greetings, host games, etc.");

        Node things = add(mainSection, element("section", "id", "some-things-you-can-do-with-eggdrop"));
        Node h2 = add(things, element("h2"));
        addText(h2, "Some things you can do with Eggdrop");
        link(h2, "#some-things-you-can-do-with-eggdrop", "¶", "class", "headerlink", "title", "Link to this heading");
        addParagraph(things, "Eggdrop has a large number of features, such as:");

        Node featureList = add(things, element("ul", "class", "simple"));
        addFeature(featureList, "using/users.html", "Channel Management");
        addSimpleFeature(featureList, "Running Tcl Scripts");
        addFeature(featureList, "using/ircv3.html", "Integration of the most current IRCv3 capabilities");
        addFeature(featureList, "using/botnet.html", "The ability to link multiple Eggdrops together and share userfiles");
        addFeature(featureList, "using/tls.html", "TLS Support");
        addFeature(featureList, "using/ipv6.html", "IPv6 Support");
        addFeature(featureList, "using/twitchinfo.html", "Twitch Support");
        addSimpleFeature(featureList, "… and much much more!");

        Node get = add(mainSection, element("section", "id", "how-to-get-eggdrop"));
        addHeading(get, "h2", "How to get Eggdrop", "how-to-get-eggdrop");
        Node getP = add(get, element("p"));
        addText(getP, "The Eggdrop project source code is hosted at ");
        addArticleLink(getP, "https://github.com/eggheads/eggdrop", "https://github.com/eggheads/eggdrop");
        addText(getP, ". You can clone it via git, or alternatively a copy of the current stable snapshot is located at ");
        addArticleLink(getP, "https://geteggdrop.com", "https://geteggdrop.com");
        addText(getP, ". Additional information can be found on the official Eggdrop webpage at ");
        addArticleLink(getP, "https://www.eggheads.org", "https://www.eggheads.org");
        addText(getP, ". For more information, see ");
        addArticleLink(getP, "install/install.html", "Installing Eggdrop");

        Node install = add(mainSection, element("section", "id", "how-to-install-eggdrop"));
        addHeading(install, "h2", "How to install Eggdrop", "how-to-install-eggdrop");

        Node prerequisites = add(install, element("section", "id", "installation-pre-requisites"));
        addHeading(prerequisites, "h3", "Installation Pre-requisites", "installation-pre-requisites");
        addParagraph(prerequisites,
                "Eggdrop requires Tcl (and its development header files) to be present on the system it is compiled on. It is also strongly encouraged to install openssl (and its development header files) to enable TLS-protected network communication.");

        Node installation = add(install, element("section", "id", "installation"));
        addHeading(installation, "h3", "Installation", "installation");
        addParagraph(installation, "A guide to quickly installing Eggdrop can be found here.");

        Node help = add(mainSection, element("section", "id", "where-to-find-more-help"));
        addHeading(help, "h2", "Where to find more help", "where-to-find-more-help");
        addParagraph(help, "The Eggheads development team can be found lurking on #eggdrop on the Libera network (irc.libera.chat).");

        addAllTocSections(help);
        add(article, element("div", "class", "clearer"));

        Node footerWrapper = add(body, element("div", "class", "footer-wrapper"));
        Node footer = add(footerWrapper, element("div", "class", "footer"));
        Node left = add(footer, element("div", "class", "left"));
        Node footerNavigation = add(left, element("div", "role", "navigation", "aria-label", "related navigaton"));
        link(footerNavigation, "install/readme.html", "next", "title", "README");
        add(left, element("div", "role", "note", "aria-label", "source link"));

        Node right = add(footer, element("div", "class", "right"));
        Node contentInfo = add(right, element("div", "class", "footer", "role", "contentinfo"));
        addText(contentInfo, "© Copyright 2025, Eggheads. Last updated on Aug 15, 2025. Created using ");
        link(contentInfo, "https://www.sphinx-doc.org/", "Sphinx");
        addText(contentInfo, " 8.2.3.");
        add(footer, element("div", "class", "clearer"));

        return html;
    }

    private static void addFeature(Node list, String href, String label) {
        Node li = add(list, element("li"));
        Node p = add(li, element("p"));
        addArticleLink(p, href, label);
    }

    private static void addSimpleFeature(Node list, String label) {
        Node li = add(list, element("li"));
        Node p = add(li, element("p"));
        addText(p, label);
    }

    private static void addHeading(Node parent, String tag, String label, String id) {
        Node heading = add(parent, element(tag));
        addText(heading, label);
        link(heading, "#" + id, "¶", "class", "headerlink", "title", "Link to this heading");
    }

    private static void addAllTocSections(Node parent) {
        tocSection(parent, "Installing Eggdrop", entries(
                "install/readme.html|README|notice=Notice;what-is-eggdrop=What is Eggdrop?;how-to-get-eggdrop=How to Get Eggdrop;system-pre-requisites=System Pre-Requisites;minimum-requirements=Minimum Requirements;quick-startup=Quick Startup;upgrading=Upgrading;command-line=Command Line;auto-starting-eggdrop=Auto-starting Eggdrop;documentation=Documentation;obtaining-help=Obtaining Help",
                "install/install.html|Installing Eggdrop|quick-startup=Quick Startup;cygwin-requirements-windows=Cygwin Requirements (Windows);modules=Modules",
                "install/upgrading.html|Upgrading Eggdrop|how-to-upgrade=How to Upgrade;must-read-changes-for-eggdrop-v1-10=Must-read changes for Eggdrop v1.10"));

        tocSection(parent, "Using Eggdrop", entries(
                "using/features.html|Eggdrop Features",
                "using/core.html|Eggdrop Core Settings|executable-path=Executable Path;basic-settings=Basic Settings;log-files=Log Files;console-settings=Console Settings;file-and-directory-settings=File and Directory Settings;botnet-dcc-telnet-settings=Botnet/Dcc/Telnet Settings;advanced-settings=Advanced Settings;ssl-settings=SSL Settings;modules=Modules;scripts=Scripts",
                "using/partyline.html|The Party Line",
                "using/autoscripts.html|Eggdrop Autoscripts|autoscripts-usage=Autoscripts usage;autoscripts-file-structure=Autoscripts File Structure;development-hints=Development hints;tcl-commands=Tcl Commands",
                "using/users.html|Users and Flags",
                "using/bans.html|Bans, Invites, and Exempts",
                "using/botnet.html|Botnet Sharing and Linking|what-is-a-botnet=What is a botnet?;terms=Terms;example-bottrees=Example bottrees;bot-flags=Bot Flags;adding-and-linking-bots=Adding and linking bots;using-botflags=Using botflags;making-bots-share-user-records=Making bots share user records;using-certificates-to-authenticate-eggdrops=Using certificates to authenticate Eggdrops",
                "using/ipv6.html|IPv6 support|about=About;installation=Installation;usage=Usage;ctcp-chat-chat4-chat6=CTCP CHAT/CHAT4/CHAT6;settings=Settings",
                "using/tls.html|TLS support|about=About;installation=Installation;usage=Usage;keys-certificates-and-authentication=Keys, certificates and authentication;ssl-tls-settings=SSL/TLS Settings",
                "using/ircv3.html|IRCv3 support|about=About;usage=Usage;supported-cap-capabilities=Supported CAP capabilities;errata=Errata",
                "using/accounts.html|Account tracking in Eggdrop|required-server-capabilities=Required Server Capabilities;enabling-eggdrop-account-tracking=Enabling Eggdrop Account Tracking;checking-account-tracking-status=Checking Account-tracking Status;determining-if-a-server-supports-account-capabilities=Determining if a Server Supports Account Capabilities;best-effort-account-tracking=Best-Effort Account Tracking;using-accounts-with-tcl-scripts=Using Accounts with Tcl Scripts",
                "using/pbkdf2info.html|Encryption/Hashing|background=Background;usage=Usage;tcl-interface=Tcl Interface",
                "using/python.html|Using the Python Module|system-requirements=System Requirements;loading-python=Loading Python;reloading-python-scripts=Reloading Python Scripts;multithreading-and-async=Multithreading and async;eggdrop-python-commands=Eggdrop Python Commands;writing-an-eggdrop-python-script=Writing an Eggdrop Python script",
                "using/twitchinfo.html|Twitch|disclaimer=Disclaimer;registering-with-twitch=Registering with Twitch;editing-the-config-file=Editing the config file;twitch-web-ui-functions=Twitch web UI functions;twitch-irc-limitations=Twitch IRC limitations",
                "using/tricks.html|Advanced Tips|renaming-commands=Renaming commands;keeping-logs=Keeping Logs;self-logging=Self-logging;modifying-default-strings=Modifying Default Strings;modularizing-your-config-file=Modularizing Your Config File;variables-in-your-config=Variables in Your Config",
                "using/text-sub.html|Textfile Substitutions",
                "using/tcl-commands.html|Eggdrop Tcl Commands|output-commands=Output Commands;user-record-manipulation-commands=User Record Manipulation Commands;channel-commands=Channel Commands;dcc-commands=DCC Commands;notes-module=Notes Module;assoc-module=Assoc Module;compress-module=Compress Module;filesys-module=Filesys Module;pbkdf2-module=PBKDF2 Module;miscellaneous-commands=Miscellaneous Commands;global-variables=Global Variables;binds=Binds;control-procedures=Control Procedures;tcp-connections=TCP Connections;match-characters=Match Characters",
                "using/twitch-tcl-commands.html|Eggdrop Twitch Tcl Commands|commands=Commands;binds=Binds",
                "using/patch.html|Patching Eggdrop|submitting-a-patch-via-github=Submitting a patch via GitHub"));

        tocSection(parent, "Tutorials", entries(
                "tutorials/setup.html|Setting Up Eggdrop|prerequisites=Prerequisites;the-super-short-version=The super-short version;getting-the-source=Getting the source;installation=Installation;configuration=Configuration;starting-the-eggdrop=Starting the Eggdrop",
                "tutorials/firststeps.html|Common First Steps|log-on-to-the-partyline=Log on to the partyline;id1=Common first steps;automatically-restarting-an-eggdrop=Automatically restarting an Eggdrop;authenticating-with-nickserv=Authenticating with NickServ;setting-up-sasl-authentication=Setting up SASL authentication",
                "tutorials/tlssetup.html|Enabling TLS Security on Eggdrop|pre-requisites=Pre-requisites;connecting-to-a-tls-enabled-irc-server=Connecting to a TLS-enabled IRC server;protecting-botnet-communications=Protecting Botnet Communications;additional-information=Additional Information",
                "tutorials/userfilesharing.html|Sharing Userfiles|how-to-share-userfiles-the-super-short-version=How to share userfiles- the super-short version;explaining-the-linking-sharing-process=Explaining the Linking/Sharing Process",
                "tutorials/firstscript.html|Writing an Eggdrop Tcl Script",
                "tutorials/module.html|Writing a Basic Eggdrop Module|module-header=Module Header;required-code=Required Code;adding-a-partyline-command=Adding a Partyline Command;adding-a-tcl-command=Adding a Tcl Command;adding-a-tcl-bind=Adding a Tcl Bind"));

        tocSection(parent, "Eggdrop Modules", entries(
                "modules/index.html|Eggdrop Module Information|what-are-modules=What are modules?;how-to-install-a-module=How to install a module;can-i-compile-eggdrop-without-dynamic-modules-static-compile=Can I compile Eggdrop without dynamic modules? (Static compile)",
                "modules/included.html|Modules included with Eggdrop",
                "modules/writing.html|How to Write an Eggdrop Module|module-requirements=Module requirements;what-to-do-with-a-module=What to do with a module?",
                "modules/internals.html|Eggdrop Bind Internals|general-workflow-to-create-a-new-bind=General Workflow To Create a New Bind;adding-a-new-bind-type-to-the-bind-table=Adding a New Bind Type to the Bind Table;adding-bind-functionality=Adding Bind Functionality;using-the-bind-in-tcl=Using the Bind in Tcl;triggering-any-bind=Triggering any Bind;c-binding=C Binding;c-handler=C Handler;summary=Summary"));

        Node included = add(parent, element("div", "class", "toctree-wrapper compound"));
        caption(included, "Eggdrop Modules");
        Node includedList = add(included, element("ul"));
        Node includedLi = add(includedList, element("li", "class", "toctree-l1"));
        internalLink(includedLi, "modules/included.html", "Modules included with Eggdrop");
        Node modulesList = add(includedLi, element("ul"));
        String[][] modules = {
                {"assoc", "Assoc Module"}, {"blowfish", "Blowfish Module"}, {"channels", "Channels Module"},
                {"compress", "Compress Module"}, {"console", "Console Module"}, {"ctcp", "CTCP Module"},
                {"dns", "DNS Module"}, {"filesys", "Filesys Module"}, {"ident", "Ident Module"},
                {"irc", "IRC Module"}, {"notes", "Notes Module"}, {"pbkdf2", "PBKDF2 Module"},
                {"python", "Python Module"}, {"seen", "Seen Module"}, {"server", "Server Module"},
                {"share", "Share Module"}, {"transfer", "Transfer Module"}, {"twitch", "Twitch Module"},
                {"woobie", "Woobie Module"}, {"uptime", "Uptime Module"}
        };
        for (String[] module : modules) {
            Node li = add(modulesList, element("li", "class", "toctree-l2"));
            internalLink(li, "modules/mod/" + module[0] + ".html", module[1]);
        }

        tocSection(parent, "Eggdrop Modules", entries(
                "modules/index.html|Eggdrop Module Information|what-are-modules=What are modules?;how-to-install-a-module=How to install a module;can-i-compile-eggdrop-without-dynamic-modules-static-compile=Can I compile Eggdrop without dynamic modules? (Static compile)",
                "modules/included.html|Modules included with Eggdrop",
                "modules/writing.html|How to Write an Eggdrop Module|module-requirements=Module requirements;what-to-do-with-a-module=What to do with a module?",
                "modules/internals.html|Eggdrop Bind Internals|general-workflow-to-create-a-new-bind=General Workflow To Create a New Bind;adding-a-new-bind-type-to-the-bind-table=Adding a New Bind Type to the Bind Table;adding-bind-functionality=Adding Bind Functionality;using-the-bind-in-tcl=Using the Bind in Tcl;triggering-any-bind=Triggering any Bind;c-binding=C Binding;c-handler=C Handler;summary=Summary"));

        tocSection(parent, "About Eggdrop", entries(
                "about/about.html|About Eggdrop",
                "about/legal.html|Boring legal stuff"));
    }

    public static void main(String[] args) throws IOException {
        if (args.length == 0) {
            throw new IllegalArgumentException("A target file path is required.");
        }

        Node document = buildDocument();
        StringBuilder output = new StringBuilder("<!DOCTYPE html>\n");
        serialize(document, output, 0);
        Files.writeString(Path.of(args[0]), output.toString(), StandardCharsets.UTF_8);
    }
}
