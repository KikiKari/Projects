// abstraction-provenance: {"artifact_sha256": "b3b17c3c29acfd8000f9db35ea41898532f129210d30ef36545fb440282949d1", "source_sha256": "e48c1623d8fdce193daf72caa7d76d4da5acf28c8842186c21c07f8cfddb5613", "target_language": "c"}
// index.html — portiert nach c
// Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/eggdrop/index.html
// auch in: OpenClaw@gateway2:skills/scripting-utils/references/eggdrop/index.html
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct {
    const char *page;
    const char *title;
    const char *children;
} Entry;

typedef struct {
    const char *title;
    const Entry *entries;
    size_t count;
} Group;

static const Entry installing[] = {
    {"install/readme.html", "README",
     "notice=Notice;what-is-eggdrop=What is Eggdrop?;how-to-get-eggdrop=How to Get Eggdrop;system-pre-requisites=System Pre-Requisites;minimum-requirements=Minimum Requirements;quick-startup=Quick Startup;upgrading=Upgrading;command-line=Command Line;auto-starting-eggdrop=Auto-starting Eggdrop;documentation=Documentation;obtaining-help=Obtaining Help"},
    {"install/install.html", "Installing Eggdrop",
     "quick-startup=Quick Startup;cygwin-requirements-windows=Cygwin Requirements (Windows);modules=Modules"},
    {"install/upgrading.html", "Upgrading Eggdrop",
     "how-to-upgrade=How to Upgrade;must-read-changes-for-eggdrop-v1-10=Must-read changes for Eggdrop v1.10"}
};

static const Entry using_eggdrop[] = {
    {"using/features.html", "Eggdrop Features", ""},
    {"using/core.html", "Eggdrop Core Settings",
     "executable-path=Executable Path;basic-settings=Basic Settings;log-files=Log Files;console-settings=Console Settings;file-and-directory-settings=File and Directory Settings;botnet-dcc-telnet-settings=Botnet/Dcc/Telnet Settings;advanced-settings=Advanced Settings;ssl-settings=SSL Settings;modules=Modules;scripts=Scripts"},
    {"using/partyline.html", "The Party Line", ""},
    {"using/autoscripts.html", "Eggdrop Autoscripts",
     "autoscripts-usage=Autoscripts usage;autoscripts-file-structure=Autoscripts File Structure;development-hints=Development hints;tcl-commands=Tcl Commands"},
    {"using/users.html", "Users and Flags", ""},
    {"using/bans.html", "Bans, Invites, and Exempts", ""},
    {"using/botnet.html", "Botnet Sharing and Linking",
     "what-is-a-botnet=What is a botnet?;terms=Terms;example-bottrees=Example bottrees;bot-flags=Bot Flags;adding-and-linking-bots=Adding and linking bots;using-botflags=Using botflags;making-bots-share-user-records=Making bots share user records;using-certificates-to-authenticate-eggdrops=Using certificates to authenticate Eggdrops"},
    {"using/ipv6.html", "IPv6 support",
     "about=About;installation=Installation;usage=Usage;ctcp-chat-chat4-chat6=CTCP CHAT/CHAT4/CHAT6;settings=Settings"},
    {"using/tls.html", "TLS support",
     "about=About;installation=Installation;usage=Usage;keys-certificates-and-authentication=Keys, certificates and authentication;ssl-tls-settings=SSL/TLS Settings"},
    {"using/ircv3.html", "IRCv3 support",
     "about=About;usage=Usage;supported-cap-capabilities=Supported CAP capabilities;errata=Errata"},
    {"using/accounts.html", "Account tracking in Eggdrop",
     "required-server-capabilities=Required Server Capabilities;enabling-eggdrop-account-tracking=Enabling Eggdrop Account Tracking;checking-account-tracking-status=Checking Account-tracking Status;determining-if-a-server-supports-account-capabilities=Determining if a Server Supports Account Capabilities;best-effort-account-tracking=Best-Effort Account Tracking;using-accounts-with-tcl-scripts=Using Accounts with Tcl Scripts"},
    {"using/pbkdf2info.html", "Encryption/Hashing",
     "background=Background;usage=Usage;tcl-interface=Tcl Interface"},
    {"using/python.html", "Using the Python Module",
     "system-requirements=System Requirements;loading-python=Loading Python;reloading-python-scripts=Reloading Python Scripts;multithreading-and-async=Multithreading and async;eggdrop-python-commands=Eggdrop Python Commands;writing-an-eggdrop-python-script=Writing an Eggdrop Python script"},
    {"using/twitchinfo.html", "Twitch",
     "disclaimer=Disclaimer;registering-with-twitch=Registering with Twitch;editing-the-config-file=Editing the config file;twitch-web-ui-functions=Twitch web UI functions;twitch-irc-limitations=Twitch IRC limitations"},
    {"using/tricks.html", "Advanced Tips",
     "renaming-commands=Renaming commands;keeping-logs=Keeping Logs;self-logging=Self-logging;modifying-default-strings=Modifying Default Strings;modularizing-your-config-file=Modularizing Your Config File;variables-in-your-config=Variables in Your Config"},
    {"using/text-sub.html", "Textfile Substitutions", ""},
    {"using/tcl-commands.html", "Eggdrop Tcl Commands",
     "output-commands=Output Commands;user-record-manipulation-commands=User Record Manipulation Commands;channel-commands=Channel Commands;dcc-commands=DCC Commands;notes-module=Notes Module;assoc-module=Assoc Module;compress-module=Compress Module;filesys-module=Filesys Module;pbkdf2-module=PBKDF2 Module;miscellaneous-commands=Miscellaneous Commands;global-variables=Global Variables;binds=Binds;control-procedures=Control Procedures;tcp-connections=TCP Connections;match-characters=Match Characters"},
    {"using/twitch-tcl-commands.html", "Eggdrop Twitch Tcl Commands",
     "commands=Commands;binds=Binds"},
    {"using/patch.html", "Patching Eggdrop",
     "submitting-a-patch-via-github=Submitting a patch via GitHub"}
};

static const Entry tutorials[] = {
    {"tutorials/setup.html", "Setting Up Eggdrop",
     "prerequisites=Prerequisites;the-super-short-version=The super-short version;getting-the-source=Getting the source;installation=Installation;configuration=Configuration;starting-the-eggdrop=Starting the Eggdrop"},
    {"tutorials/firststeps.html", "Common First Steps",
     "log-on-to-the-partyline=Log on to the partyline;id1=Common first steps;automatically-restarting-an-eggdrop=Automatically restarting an Eggdrop;authenticating-with-nickserv=Authenticating with NickServ;setting-up-sasl-authentication=Setting up SASL authentication"},
    {"tutorials/tlssetup.html", "Enabling TLS Security on Eggdrop",
     "pre-requisites=Pre-requisites;connecting-to-a-tls-enabled-irc-server=Connecting to a TLS-enabled IRC server;protecting-botnet-communications=Protecting Botnet Communications;additional-information=Additional Information"},
    {"tutorials/userfilesharing.html", "Sharing Userfiles",
     "how-to-share-userfiles-the-super-short-version=How to share userfiles- the super-short version;explaining-the-linking-sharing-process=Explaining the Linking/Sharing Process"},
    {"tutorials/firstscript.html", "Writing an Eggdrop Tcl Script", ""},
    {"tutorials/module.html", "Writing a Basic Eggdrop Module",
     "module-header=Module Header;required-code=Required Code;adding-a-partyline-command=Adding a Partyline Command;adding-a-tcl-command=Adding a Tcl Command;adding-a-tcl-bind=Adding a Tcl Bind"}
};

static const Entry modules[] = {
    {"modules/index.html", "Eggdrop Module Information",
     "what-are-modules=What are modules?;how-to-install-a-module=How to install a module;can-i-compile-eggdrop-without-dynamic-modules-static-compile=Can I compile Eggdrop without dynamic modules? (Static compile)"},
    {"modules/included.html", "Modules included with Eggdrop",
     ""},
    {"modules/writing.html", "How to Write an Eggdrop Module",
     "module-requirements=Module requirements;what-to-do-with-a-module=What to do with a module?"},
    {"modules/internals.html", "Eggdrop Bind Internals",
     "general-workflow-to-create-a-new-bind=General Workflow To Create a New Bind;adding-a-new-bind-type-to-the-bind-table=Adding a New Bind Type to the Bind Table;adding-bind-functionality=Adding Bind Functionality;using-the-bind-in-tcl=Using the Bind in Tcl;triggering-any-bind=Triggering any Bind;c-binding=C Binding;c-handler=C Handler;summary=Summary"}
};

static const Entry about[] = {
    {"about/about.html", "About Eggdrop", ""},
    {"about/legal.html", "Boring legal stuff", ""}
};

static const Entry module_children[] = {
    {"modules/mod/assoc.html", "Assoc Module", ""},
    {"modules/mod/blowfish.html", "Blowfish Module", ""},
    {"modules/mod/channels.html", "Channels Module", ""},
    {"modules/mod/compress.html", "Compress Module", ""},
    {"modules/mod/console.html", "Console Module", ""},
    {"modules/mod/ctcp.html", "CTCP Module", ""},
    {"modules/mod/dns.html", "DNS Module", ""},
    {"modules/mod/filesys.html", "Filesys Module", ""},
    {"modules/mod/ident.html", "Ident Module", ""},
    {"modules/mod/irc.html", "IRC Module", ""},
    {"modules/mod/notes.html", "Notes Module", ""},
    {"modules/mod/pbkdf2.html", "PBKDF2 Module", ""},
    {"modules/mod/python.html", "Python Module", ""},
    {"modules/mod/seen.html", "Seen Module", ""},
    {"modules/mod/server.html", "Server Module", ""},
    {"modules/mod/share.html", "Share Module", ""},
    {"modules/mod/transfer.html", "Transfer Module", ""},
    {"modules/mod/twitch.html", "Twitch Module", ""},
    {"modules/mod/woobie.html", "Woobie Module", ""},
    {"modules/mod/uptime.html", "Uptime Module", ""}
};

static const Group groups[] = {
    {"Installing Eggdrop", installing, sizeof installing / sizeof installing[0]},
    {"Using Eggdrop", using_eggdrop, sizeof using_eggdrop / sizeof using_eggdrop[0]},
    {"Tutorials", tutorials, sizeof tutorials / sizeof tutorials[0]},
    {"Eggdrop Modules", modules, sizeof modules / sizeof modules[0]},
    {"About Eggdrop", about, sizeof about / sizeof about[0]}
};

static void write_link(FILE *out, const char *page, const char *title,
                       const char *class_name, const char *level)
{
    fprintf(out, "<li class=\"%s\"><a class=\"reference internal\" href=\"%s\">%s</a>",
            class_name, page, title);
    (void)level;
}

static void write_children(FILE *out, const char *page, const char *children)
{
    char *copy, *item, *saveptr = NULL;

    if (children == NULL || *children == '\0')
        return;

    copy = (char *)malloc(strlen(children) + 1);
    if (!copy)
        return;
    strcpy(copy, children);

    fputs("<ul>", out);
    for (item = strtok_r(copy, ";", &saveptr);
         item != NULL;
         item = strtok_r(NULL, ";", &saveptr)) {
        char *equals = strchr(item, '=');
        if (equals != NULL) {
            *equals = '\0';
            fprintf(out,
                    "<li class=\"toctree-l2\"><a class=\"reference internal\" href=\"%s#%s\">%s</a></li>",
                    page, item, equals + 1);
        }
    }
    fputs("</ul>", out);
    free(copy);
}

static void write_group_list(FILE *out, const Group *group, int detailed)
{
    size_t i;

    fprintf(out, "<p class=\"caption\" role=\"heading\"><span class=\"caption-text\">%s</span></p><ul>",
            group->title);

    for (i = 0; i < group->count; ++i) {
        const Entry *entry = &group->entries[i];
        const char *class_name = detailed ? "toctree-l1" : "toctree-l1";

        write_link(out, entry->page, entry->title, class_name, NULL);

        if (detailed) {
            if (strcmp(entry->page, "modules/included.html") == 0) {
                size_t j;
                fputs("<ul>", out);
                for (j = 0; j < sizeof module_children / sizeof module_children[0]; ++j) {
                    fprintf(out,
                            "<li class=\"toctree-l2\"><a class=\"reference internal\" href=\"%s\">%s</a></li>",
                            module_children[j].page, module_children[j].title);
                }
                fputs("</ul>", out);
            } else {
                write_children(out, entry->page, entry->children);
            }
        }
        fputs("</li>", out);
    }
    fputs("</ul>", out);
}

static void write_sidebar(FILE *out)
{
    size_t i, j;

    fputs("<div class=\"sidebar\"><h3>Table of Contents</h3>", out);
    for (i = 0; i < sizeof groups / sizeof groups[0]; ++i) {
        const Group *group = &groups[i];
        fprintf(out,
                "<p class=\"caption\" role=\"heading\"><span class=\"caption-text\">%s</span></p><ul>",
                group->title);
        for (j = 0; j < group->count; ++j) {
            fprintf(out,
                    "<li class=\"toctree-l1\"><a class=\"reference internal\" href=\"%s\">%s</a></li>",
                    group->entries[j].page, group->entries[j].title);
        }
        fputs("</ul>", out);
    }

    fputs("<div role=\"search\"><h3 style=\"margin-top: 1.5em;\">Search</h3>"
          "<form class=\"search\" action=\"search.html\" method=\"get\">"
          "<input type=\"text\" name=\"q\" /><input type=\"submit\" value=\"Go\" />"
          "</form></div></div>", out);
}

static void write_body(FILE *out)
{
    size_t i;

    fputs(
        "<section id=\"eggdrop-an-open-source-irc-bot\">"
        "<h1>Eggdrop, an open source IRC bot<a class=\"headerlink\" href=\"#eggdrop-an-open-source-irc-bot\" title=\"Link to this heading\">¶</a></h1>"
        "<p>Eggdrop is a free, open source software program built to assist in managing an IRC channel. It is the world’s oldest actively-maintained IRC bot and was designed to be easily used and expanded on via it’s ability to run Tcl scripts. Eggdrop can join IRC channels and perorm automated tasks such as protecting the channel from abuse, assisting users obtain their op/voice status, provide information and greetings, host games, etc.</p>"
        "<section id=\"some-things-you-can-do-with-eggdrop\">"
        "<h2>Some things you can do with Eggdrop<a class=\"headerlink\" href=\"#some-things-you-can-do-with-eggdrop\" title=\"Link to this heading\">¶</a></h2>"
        "<p>Eggdrop has a large number of features, such as:</p><ul class=\"simple\">"
        "<li><p><a class=\"reference external\" href=\"using/users.html\">Channel Management</a></p></li>"
        "<li><p>Running Tcl Scripts</p></li>"
        "<li><p><a class=\"reference external\" href=\"using/ircv3.html\">Integration of the most current IRCv3 capabilities</a></p></li>"
        "<li><p><a class=\"reference external\" href=\"using/botnet.html\">The ability to link multiple Eggdrops together and share userfiles</a></p></li>"
        "<li><p><a class=\"reference external\" href=\"using/tls.html\">TLS Support</a></p></li>"
        "<li><p><a class=\"reference external\" href=\"using/ipv6.html\">IPv6 Support</a></p></li>"
        "<li><p><a class=\"reference external\" href=\"using/twitchinfo.html\">Twitch Support</a></p></li>"
        "<li><p>… and much much more!</p></li></ul></section>"
        "<section id=\"how-to-get-eggdrop\">"
        "<h2>How to get Eggdrop<a class=\"headerlink\" href=\"#how-to-get-eggdrop\" title=\"Link to this heading\">¶</a></h2>"
        "<p>The Eggdrop project source code is hosted at <a class=\"reference external\" href=\"https://github.com/eggheads/eggdrop\">https://github.com/eggheads/eggdrop</a>. You can clone it via git, or alternatively a copy of the current stable snapshot is located at <a class=\"reference external\" href=\"https://geteggdrop.com\">https://geteggdrop.com</a>. Additional information can be found on the official Eggdrop webpage at <a class=\"reference external\" href=\"https://www.eggheads.org\">https://www.eggheads.org</a>. For more information, see <a class=\"reference external\" href=\"install/install.html\">Installing Eggdrop</a></p>"
        "</section>"
        "<section id=\"how-to-install-eggdrop\">"
        "<h2>How to install Eggdrop<a class=\"headerlink\" href=\"#how-to-install-eggdrop\" title=\"Link to this heading\">¶</a></h2>"
        "<section id=\"installation-pre-requisites\"><h3>Installation Pre-requisites<a class=\"headerlink\" href=\"#installation-pre-requisites\" title=\"Link to this heading\">¶</a></h3>"
        "<p>Eggdrop requires Tcl (and its development header files) to be present on the system it is compiled on. It is also strongly encouraged to install openssl (and its development header files) to enable TLS-protected network communication.</p></section>"
        "<section id=\"installation\"><h3>Installation<a class=\"headerlink\" href=\"#installation\" title=\"Link to this heading\">¶</a></h3>"
        "<p>A guide to quickly installing Eggdrop can be found here.</p></section></section>"
        "<section id=\"where-to-find-more-help\">"
        "<h2>Where to find more help<a class=\"headerlink\" href=\"#where-to-find-more-help\" title=\"Link to this heading\">¶</a></h2>"
        "<p>The Eggheads development team can be found lurking on #eggdrop on the Libera network (irc.libera.chat).</p>",
        out);

    for (i = 0; i < sizeof groups / sizeof groups[0]; ++i) {
        fputs("<div class=\"toctree-wrapper compound\">", out);
        write_group_list(out, &groups[i], 1);
        fputs("</div>", out);
    }
    fputs("</section></section>", out);
}

int main(int argc, char **argv)
{
    FILE *out;
    size_t i;

    if (argc != 2) {
        fprintf(stderr, "Usage: %s output-file\n", argv[0]);
        return 2;
    }

    out = fopen(argv[1], "wb");
    if (!out) {
        perror(argv[1]);
        return 1;
    }

    fputs("<!DOCTYPE html>\n<html lang=\"en\" data-content_root=\"./\"><head>"
          "<meta charset=\"utf-8\" />"
          "<meta name=\"viewport\" content=\"width=device-width, initial-scale=1.0\" />"
          "<meta name=\"viewport\" content=\"width=device-width, initial-scale=1\" />"
          "<title>Eggdrop, an open source IRC bot &#8212; Eggdrop 1.10.1 documentation</title>"
          "<link rel=\"stylesheet\" type=\"text/css\" href=\"_static/pygments.css?v=03e43079\" />"
          "<link rel=\"stylesheet\" type=\"text/css\" href=\"_static/eggdrop.css?v=ab48a1b6\" />"
          "<script src=\"_static/documentation_options.js?v=290de6c6\"></script>"
          "<script src=\"_static/doctools.js?v=9bcbadda\"></script>"
          "<script src=\"_static/sphinx_highlight.js?v=dc90522c\"></script>"
          "<link rel=\"search\" title=\"Search\" href=\"search.html\" />"
          "<link rel=\"next\" title=\"README\" href=\"install/readme.html\" />"
          "</head><body>"
          "<div class=\"header-wrapper\" role=\"banner\"><div class=\"header\">"
          "<div class=\"headertitle\"><a href=\"#\">Eggdrop 1.10.1 documentation</a></div>"
          "<div class=\"rel\" role=\"navigation\" aria-label=\"related navigation\">"
          "<a href=\"install/readme.html\" title=\"README\" accesskey=\"N\">next</a></div>"
          "</div></div><div class=\"content-wrapper\"><div class=\"content\">",
          out);

    write_sidebar(out);
    fputs("<div class=\"document\"><div class=\"documentwrapper\"><div class=\"bodywrapper\">"
          "<div class=\"body\" role=\"main\">", out);
    write_body(out);
    fputs("<div class=\"clearer\"></div></div></div></div></div>"
          "<div class=\"clearer\"></div></div></div>"
          "<div class=\"footer-wrapper\"><div class=\"footer\"><div class=\"left\">"
          "<div role=\"navigation\" aria-label=\"related navigaton\">"
          "<a href=\"install/readme.html\" title=\"README\">next</a></div>"
          "<div role=\"note\" aria-label=\"source link\"></div></div>"
          "<div class=\"right\"><div class=\"footer\" role=\"contentinfo\">"
          "&#169; Copyright 2025, Eggheads. Last updated on Aug 15, 2025. "
          "Created using <a href=\"https://www.sphinx-doc.org/\">Sphinx</a> 8.2.3."
          "</div></div><div class=\"clearer\"></div></div></div></body></html>\n",
          out);

    if (fclose(out) != 0) {
        perror(argv[1]);
        return 1;
    }
    return 0;
}
