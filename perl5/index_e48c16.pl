#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "d212feebb6d7959eb4c6736d9d1fc00c19c8da7a983af9ad1385f13fb0f48021", "source_sha256": "e48c1623d8fdce193daf72caa7d76d4da5acf28c8842186c21c07f8cfddb5613", "target_language": "perl5"}
# index.html — portiert nach perl5
# Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/eggdrop/index.html
# auch in: OpenClaw@gateway2:skills/scripting-utils/references/eggdrop/index.html
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use utf8;

sub element {
    my ($tag, $attrs, @children) = @_;
    return {
        tag      => $tag,
        attrs    => $attrs || {},
        children => \@children,
    };
}

sub text { return $_[0]; }

sub escape_html {
    my ($value) = @_;
    $value =~ s/&/&amp;/g;
    $value =~ s/</&lt;/g;
    $value =~ s/>/&gt;/g;
    return $value;
}

sub escape_attr {
    my ($value) = @_;
    $value =~ s/&/&amp;/g;
    $value =~ s/</&lt;/g;
    $value =~ s/>/&gt;/g;
    $value =~ s/"/&quot;/g;
    return $value;
}

sub render {
    my ($item) = @_;

    return escape_html($item) unless ref $item;

    my $tag = $item->{tag};
    my $result = "<$tag";
    for my $key (sort keys %{ $item->{attrs} }) {
        $result .= ' ' . $key . '="' . escape_attr($item->{attrs}{$key}) . '"';
    }

    my %void = map { $_ => 1 } qw(meta link input);
    return $result . ' />' if $void{$tag};

    $result .= '>';
    $result .= join '', map { render($_) } @{ $item->{children} };
    $result .= "</$tag>";
    return $result;
}

sub link_node {
    my ($href, $label, $class, $title, $accesskey) = @_;
    my %attrs = (href => $href);
    $attrs{class} = $class if defined $class;
    $attrs{title} = $title if defined $title;
    $attrs{accesskey} = $accesskey if defined $accesskey;
    return element('a', \%attrs, text($label));
}

sub page_data {
    my ($url, $title, $subsections) = @_;
    my @subsections;
    if (defined $subsections && length $subsections) {
        for my $item (split /;/, $subsections) {
            my ($id, $label) = split /=/, $item, 2;
            push @subsections, [$id, $label];
        }
    }
    return [$url, $title, \@subsections];
}

sub toc_page {
    my ($page, $level) = @_;
    my ($url, $title, $subsections) = @$page;
    my @children = (
        link_node($url, $title, 'reference internal'),
    );

    if (@$subsections) {
        my @nested = map {
            element('li', { class => "toctree-l" . ($level + 1) },
                link_node("$url#$_->[0]", $_->[1], 'reference internal'))
        } @$subsections;
        push @children, element('ul', {}, @nested);
    }

    return element('li', { class => "toctree-l$level" }, @children);
}

my @groups = (
    [
        'Installing Eggdrop',
        [
            page_data('install/readme.html', 'README',
                'notice=Notice;what-is-eggdrop=What is Eggdrop?;how-to-get-eggdrop=How to Get Eggdrop;system-pre-requisites=System Pre-Requisites;minimum-requirements=Minimum Requirements;quick-startup=Quick Startup;upgrading=Upgrading;command-line=Command Line;auto-starting-eggdrop=Auto-starting Eggdrop;documentation=Documentation;obtaining-help=Obtaining Help'),
            page_data('install/install.html', 'Installing Eggdrop',
                'quick-startup=Quick Startup;cygwin-requirements-windows=Cygwin Requirements (Windows);modules=Modules'),
            page_data('install/upgrading.html', 'Upgrading Eggdrop',
                'how-to-upgrade=How to Upgrade;must-read-changes-for-eggdrop-v1-10=Must-read changes for Eggdrop v1.10'),
        ],
    ],
    [
        'Using Eggdrop',
        [
            page_data('using/features.html', 'Eggdrop Features', ''),
            page_data('using/core.html', 'Eggdrop Core Settings',
                'executable-path=Executable Path;basic-settings=Basic Settings;log-files=Log Files;console-settings=Console Settings;file-and-directory-settings=File and Directory Settings;botnet-dcc-telnet-settings=Botnet/Dcc/Telnet Settings;advanced-settings=Advanced Settings;ssl-settings=SSL Settings;modules=Modules;scripts=Scripts'),
            page_data('using/partyline.html', 'The Party Line', ''),
            page_data('using/autoscripts.html', 'Eggdrop Autoscripts',
                'autoscripts-usage=Autoscripts usage;autoscripts-file-structure=Autoscripts File Structure;development-hints=Development hints;tcl-commands=Tcl Commands'),
            page_data('using/users.html', 'Users and Flags', ''),
            page_data('using/bans.html', 'Bans, Invites, and Exempts', ''),
            page_data('using/botnet.html', 'Botnet Sharing and Linking',
                'what-is-a-botnet=What is a botnet?;terms=Terms;example-bottrees=Example bottrees;bot-flags=Bot Flags;adding-and-linking-bots=Adding and linking bots;using-botflags=Using botflags;making-bots-share-user-records=Making bots share user records;using-certificates-to-authenticate-eggdrops=Using certificates to authenticate Eggdrops'),
            page_data('using/ipv6.html', 'IPv6 support',
                'about=About;installation=Installation;usage=Usage;ctcp-chat-chat4-chat6=CTCP CHAT/CHAT4/CHAT6;settings=Settings'),
            page_data('using/tls.html', 'TLS support',
                'about=About;installation=Installation;usage=Usage;keys-certificates-and-authentication=Keys, certificates and authentication;ssl-tls-settings=SSL/TLS Settings'),
            page_data('using/ircv3.html', 'IRCv3 support',
                'about=About;usage=Usage;supported-cap-capabilities=Supported CAP capabilities;errata=Errata'),
            page_data('using/accounts.html', 'Account tracking in Eggdrop',
                'required-server-capabilities=Required Server Capabilities;enabling-eggdrop-account-tracking=Enabling Eggdrop Account Tracking;checking-account-tracking-status=Checking Account-tracking Status;determining-if-a-server-supports-account-capabilities=Determining if a Server Supports Account Capabilities;best-effort-account-tracking=Best-Effort Account Tracking;using-accounts-with-tcl-scripts=Using Accounts with Tcl Scripts'),
            page_data('using/pbkdf2info.html', 'Encryption/Hashing',
                'background=Background;usage=Usage;tcl-interface=Tcl Interface'),
            page_data('using/python.html', 'Using the Python Module',
                'system-requirements=System Requirements;loading-python=Loading Python;reloading-python-scripts=Reloading Python Scripts;multithreading-and-async=Multithreading and async;eggdrop-python-commands=Eggdrop Python Commands;writing-an-eggdrop-python-script=Writing an Eggdrop Python script'),
            page_data('using/twitchinfo.html', 'Twitch',
                'disclaimer=Disclaimer;registering-with-twitch=Registering with Twitch;editing-the-config-file=Editing the config file;twitch-web-ui-functions=Twitch web UI functions;twitch-irc-limitations=Twitch IRC limitations'),
            page_data('using/tricks.html', 'Advanced Tips',
                'renaming-commands=Renaming commands;keeping-logs=Keeping Logs;self-logging=Self-logging;modifying-default-strings=Modifying Default Strings;modularizing-your-config-file=Modularizing Your Config File;variables-in-your-config=Variables in Your Config'),
            page_data('using/text-sub.html', 'Textfile Substitutions', ''),
            page_data('using/tcl-commands.html', 'Eggdrop Tcl Commands',
                'output-commands=Output Commands;user-record-manipulation-commands=User Record Manipulation Commands;channel-commands=Channel Commands;dcc-commands=DCC Commands;notes-module=Notes Module;assoc-module=Assoc Module;compress-module=Compress Module;filesys-module=Filesys Module;pbkdf2-module=PBKDF2 Module;miscellaneous-commands=Miscellaneous Commands;global-variables=Global Variables;binds=Binds;control-procedures=Control Procedures;tcp-connections=TCP Connections;match-characters=Match Characters'),
            page_data('using/twitch-tcl-commands.html', 'Eggdrop Twitch Tcl Commands',
                'commands=Commands;binds=Binds'),
            page_data('using/patch.html', 'Patching Eggdrop',
                'submitting-a-patch-via-github=Submitting a patch via GitHub'),
        ],
    ],
    [
        'Tutorials',
        [
            page_data('tutorials/setup.html', 'Setting Up Eggdrop',
                'prerequisites=Prerequisites;the-super-short-version=The super-short version;getting-the-source=Getting the source;installation=Installation;configuration=Configuration;starting-the-eggdrop=Starting the Eggdrop'),
            page_data('tutorials/firststeps.html', 'Common First Steps',
                'log-on-to-the-partyline=Log on to the partyline;id1=Common first steps;automatically-restarting-an-eggdrop=Automatically restarting an Eggdrop;authenticating-with-nickserv=Authenticating with NickServ;setting-up-sasl-authentication=Setting up SASL authentication'),
            page_data('tutorials/tlssetup.html', 'Enabling TLS Security on Eggdrop',
                'pre-requisites=Pre-requisites;connecting-to-a-tls-enabled-irc-server=Connecting to a TLS-enabled IRC server;protecting-botnet-communications=Protecting Botnet Communications;additional-information=Additional Information'),
            page_data('tutorials/userfilesharing.html', 'Sharing Userfiles',
                'how-to-share-userfiles-the-super-short-version=How to share userfiles- the super-short version;explaining-the-linking-sharing-process=Explaining the Linking/Sharing Process'),
            page_data('tutorials/firstscript.html', 'Writing an Eggdrop Tcl Script', ''),
            page_data('tutorials/module.html', 'Writing a Basic Eggdrop Module',
                'module-header=Module Header;required-code=Required Code;adding-a-partyline-command=Adding a Partyline Command;adding-a-tcl-command=Adding a Tcl Command;adding-a-tcl-bind=Adding a Tcl Bind'),
        ],
    ],
    [
        'Eggdrop Modules',
        [
            page_data('modules/index.html', 'Eggdrop Module Information',
                'what-are-modules=What are modules?;how-to-install-a-module=How to install a module;can-i-compile-eggdrop-without-dynamic-modules-static-compile=Can I compile Eggdrop without dynamic modules? (Static compile)'),
            page_data('modules/included.html', 'Modules included with Eggdrop',
                ''),
            page_data('modules/writing.html', 'How to Write an Eggdrop Module',
                'module-requirements=Module requirements;what-to-do-with-a-module=What to do with a module?'),
            page_data('modules/internals.html', 'Eggdrop Bind Internals',
                'general-workflow-to-create-a-new-bind=General Workflow To Create a New Bind;adding-a-new-bind-type-to-the-bind-table=Adding a New Bind Type to the Bind Table;adding-bind-functionality=Adding Bind Functionality;using-the-bind-in-tcl=Using the Bind in Tcl;triggering-any-bind=Triggering any Bind;c-binding=C Binding;c-handler=C Handler;summary=Summary'),
        ],
    ],
    [
        'About Eggdrop',
        [
            page_data('about/about.html', 'About Eggdrop', ''),
            page_data('about/legal.html', 'Boring legal stuff', ''),
        ],
    ],
);

my @module_subpages = (
    ['modules/mod/assoc.html', 'Assoc Module'],
    ['modules/mod/blowfish.html', 'Blowfish Module'],
    ['modules/mod/channels.html', 'Channels Module'],
    ['modules/mod/compress.html', 'Compress Module'],
    ['modules/mod/console.html', 'Console Module'],
    ['modules/mod/ctcp.html', 'CTCP Module'],
    ['modules/mod/dns.html', 'DNS Module'],
    ['modules/mod/filesys.html', 'Filesys Module'],
    ['modules/mod/ident.html', 'Ident Module'],
    ['modules/mod/irc.html', 'IRC Module'],
    ['modules/mod/notes.html', 'Notes Module'],
    ['modules/mod/pbkdf2.html', 'PBKDF2 Module'],
    ['modules/mod/python.html', 'Python Module'],
    ['modules/mod/seen.html', 'Seen Module'],
    ['modules/mod/server.html', 'Server Module'],
    ['modules/mod/share.html', 'Share Module'],
    ['modules/mod/transfer.html', 'Transfer Module'],
    ['modules/mod/twitch.html', 'Twitch Module'],
    ['modules/mod/woobie.html', 'Woobie Module'],
    ['modules/mod/uptime.html', 'Uptime Module'],
);
my ($module_group) = grep { $_->[0] eq 'Eggdrop Modules' } @groups;
my ($included_page) = grep { $_->[0] eq 'modules/included.html' } @{ $module_group->[1] };
$included_page->[2] = [map { [$_->[0], $_->[1]] } @module_subpages];

sub caption_node {
    my ($caption) = @_;
    return element('p', { class => 'caption', role => 'heading' },
        element('span', { class => 'caption-text' }, text($caption)));
}

sub sidebar_group {
    my ($caption, $pages) = @_;
    my @items = map { toc_page($_, 1) } @$pages;
    return (
        caption_node($caption),
        element('ul', {}, @items),
    );
}

my @sidebar_children = (
    element('h3', {}, text('Table of Contents')),
);
for my $group (@groups) {
    push @sidebar_children, sidebar_group($group->[0], $group->[1]);
}

push @sidebar_children,
    element('div', { role => 'search' },
        element('h3', { style => 'margin-top: 1.5em;' }, text('Search')),
        element('form', { class => 'search', action => 'search.html', method => 'get' },
            element('input', { type => 'text', name => 'q' }),
            element('input', { type => 'submit', value => 'Go' }),
        ),
    );

sub detailed_group {
    my ($caption, $pages) = @_;
    my @items = map { toc_page($_, 1) } @$pages;
    return element('div', { class => 'toctree-wrapper compound' },
        caption_node($caption),
        element('ul', {}, @items),
    );
}

my @detailed_toc = map { detailed_group($_->[0], $_->[1]) } @groups;

sub heading {
    my ($level, $id, $label) = @_;
    my $tag = 'h' . $level;
    return element($tag, { id => $id },
        text($label),
        link_node("#$id", '¶', 'headerlink', 'Link to this heading'),
    );
}

my $main_content = element('section', { id => 'eggdrop-an-open-source-irc-bot' },
    heading(1, 'eggdrop-an-open-source-irc-bot', 'Eggdrop, an open source IRC bot'),
    element('p', {},
        text('Eggdrop is a free, open source software program built to assist in managing an IRC channel. It is the world’s oldest actively-maintained IRC bot and was designed to be easily used and expanded on via it’s ability to run Tcl scripts. Eggdrop can join IRC channels and perorm automated tasks such as protecting the channel from abuse, assisting users obtain their op/voice status, provide information and greetings, host games, etc.')),

    element('section', { id => 'some-things-you-can-do-with-eggdrop' },
        heading(2, 'some-things-you-can-do-with-eggdrop', 'Some things you can do with Eggdrop'),
        element('p', {}, text('Eggdrop has a large number of features, such as:')),
        element('ul', { class => 'simple' },
            element('li', {}, element('p', {}, link_node('using/users.html', 'Channel Management', 'reference external'))),
            element('li', {}, element('p', {}, text('Running Tcl Scripts'))),
            element('li', {}, element('p', {}, link_node('using/ircv3.html', 'Integration of the most current IRCv3 capabilities', 'reference external'))),
            element('li', {}, element('p', {}, link_node('using/botnet.html', 'The ability to link multiple Eggdrops together and share userfiles', 'reference external'))),
            element('li', {}, element('p', {}, link_node('using/tls.html', 'TLS Support', 'reference external'))),
            element('li', {}, element('p', {}, link_node('using/ipv6.html', 'IPv6 Support', 'reference external'))),
            element('li', {}, element('p', {}, link_node('using/twitchinfo.html', 'Twitch Support', 'reference external'))),
            element('li', {}, element('p', {}, text('… and much much more!'))),
        ),
    ),

    element('section', { id => 'how-to-get-eggdrop' },
        heading(2, 'how-to-get-eggdrop', 'How to get Eggdrop'),
        element('p', {},
            text('The Eggdrop project source code is hosted at '),
            link_node('https://github.com/eggheads/eggdrop', 'https://github.com/eggheads/eggdrop', 'reference external'),
            text('. You can clone it via git, or alternatively a copy of the current stable snapshot is located at '),
            link_node('https://geteggdrop.com', 'https://geteggdrop.com', 'reference external'),
            text('. Additional information can be found on the official Eggdrop webpage at '),
            link_node('https://www.eggheads.org', 'https://www.eggheads.org', 'reference external'),
            text('. For more information, see '),
            link_node('install/install.html', 'Installing Eggdrop', 'reference external'),
        ),
    ),

    element('section', { id => 'how-to-install-eggdrop' },
        heading(2, 'how-to-install-eggdrop', 'How to install Eggdrop'),
        element('section', { id => 'installation-pre-requisites' },
            heading(3, 'installation-pre-requisites', 'Installation Pre-requisites'),
            element('p', {},
                text('Eggdrop requires Tcl (and its development header files) to be present on the system it is compiled on. It is also strongly encouraged to install openssl (and its development header files) to enable TLS-protected network communication.')),
        ),
        element('section', { id => 'installation' },
            heading(3, 'installation', 'Installation'),
            element('p', {}, text('A guide to quickly installing Eggdrop can be found here.')),
        ),
    ),

    element('section', { id => 'where-to-find-more-help' },
        heading(2, 'where-to-find-more-help', 'Where to find more help'),
        element('p', {},
            text('The Eggheads development team can be found lurking on #eggdrop on the Libera network (irc.libera.chat).')),
        @detailed_toc,
    ),
);

my $document = element('html', { lang => 'en', 'data-content_root' => './' },
    element('head', {},
        element('meta', { charset => 'utf-8' }),
        element('meta', { name => 'viewport', content => 'width=device-width, initial-scale=1.0' }),
        element('meta', { name => 'viewport', content => 'width=device-width, initial-scale=1' }),
        element('title', {}, text('Eggdrop, an open source IRC bot — Eggdrop 1.10.1 documentation')),
        element('link', { rel => 'stylesheet', type => 'text/css', href => '_static/pygments.css?v=03e43079' }),
        element('link', { rel => 'stylesheet', type => 'text/css', href => '_static/eggdrop.css?v=ab48a1b6' }),
        element('script', { src => '_static/documentation_options.js?v=290de6c6' }),
        element('script', { src => '_static/doctools.js?v=9bcbadda' }),
        element('script', { src => '_static/sphinx_highlight.js?v=dc90522c' }),
        element('link', { rel => 'search', title => 'Search', href => 'search.html' }),
        element('link', { rel => 'next', title => 'README', href => 'install/readme.html' }),
    ),

    element('body', {},
        element('div', { class => 'header-wrapper', role => 'banner' },
            element('div', { class => 'header' },
                element('div', { class => 'headertitle' },
                    link_node('#', 'Eggdrop 1.10.1 documentation')),
                element('div', { class => 'rel', role => 'navigation', 'aria-label' => 'related navigation' },
                    element('a', { href => 'install/readme.html', title => 'README', accesskey => 'N' }, text('next'))),
            ),
        ),

        element('div', { class => 'content-wrapper' },
            element('div', { class => 'content' },
                element('div', { class => 'sidebar' }, @sidebar_children),
                element('div', { class => 'document' },
                    element('div', { class => 'documentwrapper' },
                        element('div', { class => 'bodywrapper' },
                            element('div', { class => 'body', role => 'main' },
                                $main_content,
                                element('div', { class => 'clearer' }),
                            ),
                        ),
                    ),
                ),
                element('div', { class => 'clearer' }),
            ),
        ),

        element('div', { class => 'footer-wrapper' },
            element('div', { class => 'footer' },
                element('div', { class => 'left' },
                    element('div', { role => 'navigation', 'aria-label' => 'related navigaton' },
                        element('a', { href => 'install/readme.html', title => 'README' }, text('next'))),
                    element('div', { role => 'note', 'aria-label' => 'source link' }),
                ),
                element('div', { class => 'right' },
                    element('div', { class => 'footer', role => 'contentinfo' },
                        text('© Copyright 2025, Eggheads. Last updated on Aug 15, 2025. Created using '),
                        element('a', { href => 'https://www.sphinx-doc.org/' }, text('Sphinx')),
                        text(' 8.2.3.'),
                    ),
                ),
                element('div', { class => 'clearer' }),
            ),
        ),
    ),
);

@ARGV == 1 or die "Usage: $0 OUTPUT_FILE\n";
my $output_path = $ARGV[0];
open my $output, '>:encoding(UTF-8)', $output_path
    or die "Cannot open '$output_path' for writing: $!\n";
print {$output} "<!DOCTYPE html>\n", render($document), "\n"
    or die "Cannot write to '$output_path': $!\n";
close $output or die "Cannot close '$output_path': $!\n";
