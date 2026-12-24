<?php
// abstraction-provenance: {"artifact_sha256": "b267635572ced13a8d0185a5cc1a89c42f03a1c0772de96c9d928ac1a1ed0b1f", "source_sha256": "e48c1623d8fdce193daf72caa7d76d4da5acf28c8842186c21c07f8cfddb5613", "target_language": "php"}
// index.html — portiert nach php
// Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/eggdrop/index.html
// auch in: OpenClaw@gateway2:skills/scripting-utils/references/eggdrop/index.html
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py
function esc(string $value): string
{
    return htmlspecialchars($value, ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8');
}

function el(string $name, array $attributes = [], string $children = ''): string
{
    $attrs = '';
    foreach ($attributes as $key => $value) {
        $attrs .= ' ' . $key . '="' . esc((string) $value) . '"';
    }

    return '<' . $name . $attrs . '>' . $children . '</' . $name . '>';
}

function voidEl(string $name, array $attributes = []): string
{
    $attrs = '';
    foreach ($attributes as $key => $value) {
        $attrs .= ' ' . $key . '="' . esc((string) $value) . '"';
    }

    return '<' . $name . $attrs . ' />';
}

function text(string $value): string
{
    return esc($value);
}

function linkTo(string $href, string $label, array $attributes = []): string
{
    $attributes['href'] = $href;
    return el('a', $attributes, text($label));
}

/**
 * Jede Gruppe enthält Einträge der Form:
 * [Dokument, Titel, [[Fragment, Untertitel], ...]]
 */
$groups = [
    [
        'title' => 'Installing Eggdrop',
        'entries' => [
            ['install/readme.html', 'README', [
                ['notice', 'Notice'],
                ['what-is-eggdrop', 'What is Eggdrop?'],
                ['how-to-get-eggdrop', 'How to Get Eggdrop'],
                ['system-pre-requisites', 'System Pre-Requisites'],
                ['minimum-requirements', 'Minimum Requirements'],
                ['quick-startup', 'Quick Startup'],
                ['upgrading', 'Upgrading'],
                ['command-line', 'Command Line'],
                ['auto-starting-eggdrop', 'Auto-starting Eggdrop'],
                ['documentation', 'Documentation'],
                ['obtaining-help', 'Obtaining Help'],
            ]],
            ['install/install.html', 'Installing Eggdrop', [
                ['quick-startup', 'Quick Startup'],
                ['cygwin-requirements-windows', 'Cygwin Requirements (Windows)'],
                ['modules', 'Modules'],
            ]],
            ['install/upgrading.html', 'Upgrading Eggdrop', [
                ['how-to-upgrade', 'How to Upgrade'],
                ['must-read-changes-for-eggdrop-v1-10', 'Must-read changes for Eggdrop v1.10'],
            ]],
        ],
    ],
    [
        'title' => 'Using Eggdrop',
        'entries' => [
            ['using/features.html', 'Eggdrop Features', []],
            ['using/core.html', 'Eggdrop Core Settings', [
                ['executable-path', 'Executable Path'],
                ['basic-settings', 'Basic Settings'],
                ['log-files', 'Log Files'],
                ['console-settings', 'Console Settings'],
                ['file-and-directory-settings', 'File and Directory Settings'],
                ['botnet-dcc-telnet-settings', 'Botnet/Dcc/Telnet Settings'],
                ['advanced-settings', 'Advanced Settings'],
                ['ssl-settings', 'SSL Settings'],
                ['modules', 'Modules'],
                ['scripts', 'Scripts'],
            ]],
            ['using/partyline.html', 'The Party Line', []],
            ['using/autoscripts.html', 'Eggdrop Autoscripts', [
                ['autoscripts-usage', 'Autoscripts usage'],
                ['autoscripts-file-structure', 'Autoscripts File Structure'],
                ['development-hints', 'Development hints'],
                ['tcl-commands', 'Tcl Commands'],
            ]],
            ['using/users.html', 'Users and Flags', []],
            ['using/bans.html', 'Bans, Invites, and Exempts', []],
            ['using/botnet.html', 'Botnet Sharing and Linking', [
                ['what-is-a-botnet', 'What is a botnet?'],
                ['terms', 'Terms'],
                ['example-bottrees', 'Example bottrees'],
                ['bot-flags', 'Bot Flags'],
                ['adding-and-linking-bots', 'Adding and linking bots'],
                ['using-botflags', 'Using botflags'],
                ['making-bots-share-user-records', 'Making bots share user records'],
                ['using-certificates-to-authenticate-eggdrops', 'Using certificates to authenticate Eggdrops'],
            ]],
            ['using/ipv6.html', 'IPv6 support', [
                ['about', 'About'],
                ['installation', 'Installation'],
                ['usage', 'Usage'],
                ['ctcp-chat-chat4-chat6', 'CTCP CHAT/CHAT4/CHAT6'],
                ['settings', 'Settings'],
            ]],
            ['using/tls.html', 'TLS support', [
                ['about', 'About'],
                ['installation', 'Installation'],
                ['usage', 'Usage'],
                ['keys-certificates-and-authentication', 'Keys, certificates and authentication'],
                ['ssl-tls-settings', 'SSL/TLS Settings'],
            ]],
            ['using/ircv3.html', 'IRCv3 support', [
                ['about', 'About'],
                ['usage', 'Usage'],
                ['supported-cap-capabilities', 'Supported CAP capabilities'],
                ['errata', 'Errata'],
            ]],
            ['using/accounts.html', 'Account tracking in Eggdrop', [
                ['required-server-capabilities', 'Required Server Capabilities'],
                ['enabling-eggdrop-account-tracking', 'Enabling Eggdrop Account Tracking'],
                ['checking-account-tracking-status', 'Checking Account-tracking Status'],
                ['determining-if-a-server-supports-account-capabilities', 'Determining if a Server Supports Account Capabilities'],
                ['best-effort-account-tracking', 'Best-Effort Account Tracking'],
                ['using-accounts-with-tcl-scripts', 'Using Accounts with Tcl Scripts'],
            ]],
            ['using/pbkdf2info.html', 'Encryption/Hashing', [
                ['background', 'Background'],
                ['usage', 'Usage'],
                ['tcl-interface', 'Tcl Interface'],
            ]],
            ['using/python.html', 'Using the Python Module', [
                ['system-requirements', 'System Requirements'],
                ['loading-python', 'Loading Python'],
                ['reloading-python-scripts', 'Reloading Python Scripts'],
                ['multithreading-and-async', 'Multithreading and async'],
                ['eggdrop-python-commands', 'Eggdrop Python Commands'],
                ['writing-an-eggdrop-python-script', 'Writing an Eggdrop Python script'],
            ]],
            ['using/twitchinfo.html', 'Twitch', [
                ['disclaimer', 'Disclaimer'],
                ['registering-with-twitch', 'Registering with Twitch'],
                ['editing-the-config-file', 'Editing the config file'],
                ['twitch-web-ui-functions', 'Twitch web UI functions'],
                ['twitch-irc-limitations', 'Twitch IRC limitations'],
            ]],
            ['using/tricks.html', 'Advanced Tips', [
                ['renaming-commands', 'Renaming commands'],
                ['keeping-logs', 'Keeping Logs'],
                ['self-logging', 'Self-logging'],
                ['modifying-default-strings', 'Modifying Default Strings'],
                ['modularizing-your-config-file', 'Modularizing Your Config File'],
                ['variables-in-your-config', 'Variables in Your Config'],
            ]],
            ['using/text-sub.html', 'Textfile Substitutions', []],
            ['using/tcl-commands.html', 'Eggdrop Tcl Commands', [
                ['output-commands', 'Output Commands'],
                ['user-record-manipulation-commands', 'User Record Manipulation Commands'],
                ['channel-commands', 'Channel Commands'],
                ['dcc-commands', 'DCC Commands'],
                ['notes-module', 'Notes Module'],
                ['assoc-module', 'Assoc Module'],
                ['compress-module', 'Compress Module'],
                ['filesys-module', 'Filesys Module'],
                ['pbkdf2-module', 'PBKDF2 Module'],
                ['miscellaneous-commands', 'Miscellaneous Commands'],
                ['global-variables', 'Global Variables'],
                ['binds', 'Binds'],
                ['control-procedures', 'Control Procedures'],
                ['tcp-connections', 'TCP Connections'],
                ['match-characters', 'Match Characters'],
            ]],
            ['using/twitch-tcl-commands.html', 'Eggdrop Twitch Tcl Commands', [
                ['commands', 'Commands'],
                ['binds', 'Binds'],
            ]],
            ['using/patch.html', 'Patching Eggdrop', [
                ['submitting-a-patch-via-github', 'Submitting a patch via GitHub'],
            ]],
        ],
    ],
    [
        'title' => 'Tutorials',
        'entries' => [
            ['tutorials/setup.html', 'Setting Up Eggdrop', [
                ['prerequisites', 'Prerequisites'],
                ['the-super-short-version', 'The super-short version'],
                ['getting-the-source', 'Getting the source'],
                ['installation', 'Installation'],
                ['configuration', 'Configuration'],
                ['starting-the-eggdrop', 'Starting the Eggdrop'],
            ]],
            ['tutorials/firststeps.html', 'Common First Steps', [
                ['log-on-to-the-partyline', 'Log on to the partyline'],
                ['id1', 'Common first steps'],
                ['automatically-restarting-an-eggdrop', 'Automatically restarting an Eggdrop'],
                ['authenticating-with-nickserv', 'Authenticating with NickServ'],
                ['setting-up-sasl-authentication', 'Setting up SASL authentication'],
            ]],
            ['tutorials/tlssetup.html', 'Enabling TLS Security on Eggdrop', [
                ['pre-requisites', 'Pre-requisites'],
                ['connecting-to-a-tls-enabled-irc-server', 'Connecting to a TLS-enabled IRC server'],
                ['protecting-botnet-communications', 'Protecting Botnet Communications'],
                ['additional-information', 'Additional Information'],
            ]],
            ['tutorials/userfilesharing.html', 'Sharing Userfiles', [
                ['how-to-share-userfiles-the-super-short-version', 'How to share userfiles- the super-short version'],
                ['explaining-the-linking-sharing-process', 'Explaining the Linking/Sharing Process'],
            ]],
            ['tutorials/firstscript.html', 'Writing an Eggdrop Tcl Script', []],
            ['tutorials/module.html', 'Writing a Basic Eggdrop Module', [
                ['module-header', 'Module Header'],
                ['required-code', 'Required Code'],
                ['adding-a-partyline-command', 'Adding a Partyline Command'],
                ['adding-a-tcl-command', 'Adding a Tcl Command'],
                ['adding-a-tcl-bind', 'Adding a Tcl Bind'],
            ]],
        ],
    ],
    [
        'title' => 'Eggdrop Modules',
        'entries' => [
            ['modules/index.html', 'Eggdrop Module Information', [
                ['what-are-modules', 'What are modules?'],
                ['how-to-install-a-module', 'How to install a module'],
                ['can-i-compile-eggdrop-without-dynamic-modules-static-compile', 'Can I compile Eggdrop without dynamic modules? (Static compile)'],
            ]],
            ['modules/included.html', 'Modules included with Eggdrop', []],
            ['modules/writing.html', 'How to Write an Eggdrop Module', [
                ['module-requirements', 'Module requirements'],
                ['what-to-do-with-a-module', 'What to do with a module?'],
            ]],
            ['modules/internals.html', 'Eggdrop Bind Internals', [
                ['general-workflow-to-create-a-new-bind', 'General Workflow To Create a New Bind'],
                ['adding-a-new-bind-type-to-the-bind-table', 'Adding a New Bind Type to the Bind Table'],
                ['adding-bind-functionality', 'Adding Bind Functionality'],
                ['using-the-bind-in-tcl', 'Using the Bind in Tcl'],
                ['triggering-any-bind', 'Triggering any Bind'],
                ['c-binding', 'C Binding'],
                ['c-handler', 'C Handler'],
                ['summary', 'Summary'],
            ]],
        ],
    ],
    [
        'title' => 'About Eggdrop',
        'entries' => [
            ['about/about.html', 'About Eggdrop', []],
            ['about/legal.html', 'Boring legal stuff', []],
        ],
    ],
];

$moduleEntries = [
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
];

function caption(string $title): string
{
    return el('p', ['class' => 'caption', 'role' => 'heading'],
        el('span', ['class' => 'caption-text'], text($title))
    );
}

function renderSidebar(array $groups): string
{
    $html = '';
    foreach ($groups as $group) {
        $html .= caption($group['title']) . '<ul>';
        foreach ($group['entries'] as [$href, $title]) {
            $html .= el('li', ['class' => 'toctree-l1'],
                linkTo($href, $title, ['class' => 'reference internal'])
            );
        }
        $html .= '</ul>';
    }

    return $html;
}

function renderCompoundGroup(array $group, array $moduleEntries): string
{
    $html = caption($group['title']) . '<ul>';

    foreach ($group['entries'] as [$href, $title, $subsections]) {
        $children = linkTo($href, $title, ['class' => 'reference internal']);

        if ($href === 'modules/included.html') {
            $nested = '';
            foreach ($moduleEntries as [$moduleHref, $moduleTitle]) {
                $nested .= el('li', ['class' => 'toctree-l2'],
                    linkTo($moduleHref, $moduleTitle, ['class' => 'reference internal'])
                );
            }
            $children .= '<ul>' . $nested . '</ul>';
        } elseif ($subsections !== []) {
            $nested = '';
            foreach ($subsections as [$fragment, $subTitle]) {
                $nested .= el('li', ['class' => 'toctree-l2'],
                    linkTo($href . '#' . $fragment, $subTitle, ['class' => 'reference internal'])
                );
            }
            $children .= '<ul>' . $nested . '</ul>';
        }

        $html .= el('li', ['class' => 'toctree-l1'], $children);
    }

    return el('div', ['class' => 'toctree-wrapper compound'], $html . '</ul>');
}

$head = el('head', [], implode('', [
    voidEl('meta', ['charset' => 'utf-8']),
    voidEl('meta', ['name' => 'viewport', 'content' => 'width=device-width, initial-scale=1.0']),
    voidEl('meta', ['name' => 'viewport', 'content' => 'width=device-width, initial-scale=1']),
    el('title', [], text('Eggdrop, an open source IRC bot — Eggdrop 1.10.1 documentation')),
    voidEl('link', ['rel' => 'stylesheet', 'type' => 'text/css', 'href' => '_static/pygments.css?v=03e43079']),
    voidEl('link', ['rel' => 'stylesheet', 'type' => 'text/css', 'href' => '_static/eggdrop.css?v=ab48a1b6']),
    voidEl('script', ['src' => '_static/documentation_options.js?v=290de6c6']),
    voidEl('script', ['src' => '_static/doctools.js?v=9bcbadda']),
    voidEl('script', ['src' => '_static/sphinx_highlight.js?v=dc90522c']),
    voidEl('link', ['rel' => 'search', 'title' => 'Search', 'href' => 'search.html']),
    voidEl('link', ['rel' => 'next', 'title' => 'README', 'href' => 'install/readme.html']),
]));

$header = el('div', ['class' => 'header-wrapper', 'role' => 'banner'],
    el('div', ['class' => 'header',
        ],
        el('div', ['class' => 'headertitle'],
            linkTo('#', 'Eggdrop 1.10.1 documentation')
        ) .
        el('div', ['class' => 'rel', 'role' => 'navigation', 'aria-label' => 'related navigation'],
            linkTo('install/readme.html', 'next', ['title' => 'README', 'accesskey' => 'N'])
        )
    )
);

$sidebar = el('div', ['class' => 'sidebar'],
    el('h3', [], text('Table of Contents')) .
    renderSidebar($groups) .
    el('div', ['role' => 'search'],
        el('h3', ['style' => 'margin-top: 1.5em;'], text('Search')) .
        el('form', ['class' => 'search', 'action' => 'search.html', 'method' => 'get'],
            voidEl('input', ['type' => 'text', 'name' => 'q']) .
            voidEl('input', ['type' => 'submit', 'value' => 'Go'])
        )
    )
);

$article = '';
$article .= el('h1', [],
    text('Eggdrop, an open source IRC bot') .
    linkTo('#eggdrop-an-open-source-irc-bot', '¶', ['class' => 'headerlink', 'title' => 'Link to this heading'])
);
$article .= el('p', [], text('Eggdrop is a free, open source software program built to assist in managing an IRC channel. It is the world’s oldest actively-maintained IRC bot and was designed to be easily used and expanded on via it’s ability to run Tcl scripts. Eggdrop can join IRC channels and perorm automated tasks such as protecting the channel from abuse, assisting users obtain their op/voice status, provide information and greetings, host games, etc.'));

$article .= el('section', ['id' => 'some-things-you-can-do-with-eggdrop'],
    el('h2', [],
        text('Some things you can do with Eggdrop') .
        linkTo('#some-things-you-can-do-with-eggdrop', '¶', ['class' => 'headerlink', 'title' => 'Link to this heading'])
    ) .
    el('p', [], text('Eggdrop has a large number of features, such as:')) .
    el('ul', ['class' => 'simple'],
        el('li', [], el('p', [], linkTo('using/users.html', 'Channel Management', ['class' => 'reference external']))) .
        el('li', [], el('p', [], text('Running Tcl Scripts'))) .
        el('li', [], el('p', [], linkTo('using/ircv3.html', 'Integration of the most current IRCv3 capabilities', ['class' => 'reference external']))) .
        el('li', [], el('p', [], linkTo('using/botnet.html', 'The ability to link multiple Eggdrops together and share userfiles', ['class' => 'reference external']))) .
        el('li', [], el('p', [], linkTo('using/tls.html', 'TLS Support', ['class' => 'reference external']))) .
        el('li', [], el('p', [], linkTo('using/ipv6.html', 'IPv6 Support', ['class' => 'reference external']))) .
        el('li', [], el('p', [], linkTo('using/twitchinfo.html', 'Twitch Support', ['class' => 'reference external']))) .
        el('li', [], el('p', [], text('… and much much more!')))
    )
);

$article .= el('section', ['id' => 'how-to-get-eggdrop'],
    el('h2', [],
        text('How to get Eggdrop') .
        linkTo('#how-to-get-eggdrop', '¶', ['class' => 'headerlink', 'title' => 'Link to this heading'])
    ) .
    el('p', [],
        text('The Eggdrop project source code is hosted at ') .
        linkTo('https://github.com/eggheads/eggdrop', 'https://github.com/eggheads/eggdrop', ['class' => 'reference external']) .
        text('. You can clone it via git, or alternatively a copy of the current stable snapshot is located at ') .
        linkTo('https://geteggdrop.com', 'https://geteggdrop.com', ['class' => 'reference external']) .
        text('. Additional information can be found on the official Eggdrop webpage at ') .
        linkTo('https://www.eggheads.org', 'https://www.eggheads.org', ['class' => 'reference external']) .
        text('. For more information, see ') .
        linkTo('install/install.html', 'Installing Eggdrop', ['class' => 'reference external'])
    )
);

$article .= el('section', ['id' => 'how-to-install-eggdrop'],
    el('h2', [],
        text('How to install Eggdrop') .
        linkTo('#how-to-install-eggdrop', '¶', ['class' => 'headerlink', 'title' => 'Link to this heading'])
    ) .
    el('section', ['id' => 'installation-pre-requisites'],
        el('h3', [],
            text('Installation Pre-requisites') .
            linkTo('#installation-pre-requisites', '¶', ['class' => 'headerlink', 'title' => 'Link to this heading'])
        ) .
        el('p', [], text('Eggdrop requires Tcl (and its development header files) to be present on the system it is compiled on. It is also strongly encouraged to install openssl (and its development header files) to enable TLS-protected network communication.'))
    ) .
    el('section', ['id' => 'installation'],
        el('h3', [],
            text('Installation') .
            linkTo('#installation', '¶', ['class' => 'headerlink', 'title' => 'Link to this heading'])
        ) .
        el('p', [], text('A guide to quickly installing Eggdrop can be found here.'))
    )
);

$article .= el('section', ['id' => 'where-to-find-more-help'],
    el('h2', [],
        text('Where to find more help') .
        linkTo('#where-to-find-more-help', '¶', ['class' => 'headerlink', 'title' => 'Link to this heading'])
    ) .
    el('p', [], text('The Eggheads development team can be found lurking on #eggdrop on the Libera network (irc.libera.chat).')) .
    implode('', array_map(
        fn(array $group): string => renderCompoundGroup($group, $moduleEntries),
        $groups
    ))
);

$document = el('section', ['id' => 'eggdrop-an-open-source-irc-bot'], $article);

$bodyContent = $header .
    el('div', ['class' => 'content-wrapper'],
        el('div', ['class' => 'content'],
            $sidebar .
            el('div', ['class' => 'document'],
                el('div', ['class' => 'documentwrapper'],
                    el('div', ['class' => 'bodywrapper'],
                        el('div', ['class' => 'body', 'role' => 'main'],
                            $document . el('div', ['class' => 'clearer'])
                        )
                    )
                )
            ) .
            el('div', ['class' => 'clearer'])
        )
    );

$footer = el('div', ['class' => 'footer-wrapper'],
    el('div', ['class' => 'footer'],
        el('div', ['class' => 'left'],
            el('div', ['role' => 'navigation', 'aria-label' => 'related navigaton'],
                linkTo('install/readme.html', 'next', ['title' => 'README'])
            ) .
            el('div', ['role' => 'note', 'aria-label' => 'source link'])
        ) .
        el('div', ['class' => 'right'],
            el('div', ['class' => 'footer', 'role' => 'contentinfo'],
                text('© Copyright 2025, Eggheads. Last updated on Aug 15, 2025. Created using ') .
                linkTo('https://www.sphinx-doc.org/', 'Sphinx') .
                text(' 8.2.3.')
            )
        ) .
        el('div', ['class' => 'clearer'])
    )
);

$html = '<!DOCTYPE html>' .
    el('html', ['lang' => 'en', 'data-content_root' => './'],
        $head .
        el('body', [], $bodyContent . $footer)
    );

if ($argc < 2 || $argv[1] === '') {
    fwrite(STDERR, "Usage: php index.php <output-file>\n");
    exit(1);
}

$written = file_put_contents($argv[1], $html);
if ($written === false) {
    fwrite(STDERR, "Could not write output file: " . $argv[1] . "\n");
    exit(1);
}
