#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "fd27a8802400536d266dadcffe906babcd8267b3ac685b5f2fa62596593d30ab", "source_sha256": "cb7e96de4df6c3d99fc312df6c72552241d20087b9d97b885f58f93f9973f873", "target_language": "perl6"}
# update-nodes-report.js — portiert nach perl6
# Quelle: javascript, OpenClaw@gateway1:scripts/update-nodes-report.js
# auch in: OpenClaw@gateway2:scripts/update-nodes-report.js
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

use JSON::Fast;

my $dashboard-path = $?FILE.IO.absolute.parent.add('../dashboards/nodes-overview.md');

my %C = (
    green  => "\x1b[32m",
    yellow => "\x1b[33m",
    red    => "\x1b[31m",
    blue   => "\x1b[34m",
    reset  => "\x1b[0m",
);

sub get-node-status() {
    my $nodes = [];

    try {
        my $proc = run('openclaw', 'nodes', 'status', '--json', :out, :err);
        my $output = $proc.out.slurp;
        my $error-output = $proc.err.slurp;

        die($error-output || "openclaw exited with status {$proc.exitcode}")
            unless $proc.exitcode == 0;

        $nodes = from-json($output);

        CATCH {
            default {
                note "{%C<red>}❌ Fehler beim Abrufen des Node-Status:{%C<reset>} $_";
                $nodes = [];
            }
        }
    }

    return $nodes;
}

sub localized-date($epoch?) {
    my $date;

    try {
        if $epoch.defined {
            my $argument = '@' ~ $epoch;
            $date = qx{TZ=Europe/Berlin date -d '$argument' '+%d.%m.%Y, %H:%M:%S'};
        } else {
            $date = qx{TZ=Europe/Berlin date '+%d.%m.%Y, %H:%M:%S'};
        }

        CATCH {
            default {
                $date = 'Invalid Date';
            }
        }
    }

    return $date.chomp || 'Invalid Date';
}

sub update-dashboard($nodes) {
    my $now = localized-date();

    # Manuelle Ergänzung statischer Konfigurationen (da nicht alle Infos über CLI)
    my @node-config = (
        { id => '1', name => 'Gateway',       os => 'Ubuntu 22.04', ip => '152.53.145.65', wg => '10.10.0.1', tunnel => '–',          mode => 'Gateway' },
        { id => '2', name => 'Netcup Server', os => 'Ubuntu 22.04', ip => '78.46.123.10',  wg => '10.10.0.2', tunnel => '–',          mode => 'Node' },
        { id => '3', name => 'xNetX VPS',     os => 'Debian 11',    ip => '5.45.105.20',   wg => '–',         tunnel => 'Port 18794', mode => 'Node' },
        { id => '4', name => 'Webhosting',    os => 'Shared Linux', ip => '–',              wg => '–',         tunnel => '–',          mode => '–' },
        { id => '5', name => 'Redmi Note 11', os => 'Android',      ip => '–',              wg => '10.10.0.5', tunnel => '–',          mode => 'Node' },
        { id => '6', name => 'Lenovo (Win)',  os => 'Windows 11',   ip => '–',              wg => '–',         tunnel => '–',          mode => 'Node' },
    );

    my @rows;

    for @node-config -> $cfg {
        my $id = $cfg<id>;
        my $prefix = $cfg<name>.split(' ')[0];

        my $node = $nodes.first(-> $n {
            my $node-id = $n<nodeId> // '';
            my $node-name = $n<name> // '';
            $node-id eq $id || $node-name.index($prefix).defined
        });

        my $status-vpn = $node
            ?? (($node<status> // '') eq 'paired' ?? '✅' !! '🔴')
            !! '⚠️';
        my $status-ssh = $cfg<tunnel> ne '–' ?? '✅' !! '❌';
        my $ssh-key = $id eq '2' || $id eq '3'
            ?? '❌ (Pending)'
            !! ($id eq '1' ?? 'Local (id_ed25519)' !! '❌');

        my $last-check = $node
            ?? localized-date($node<lastSeen>)
            !! '–';

        @rows.push("| {$id}    | {$cfg<name>} | {$cfg<os>} | {$cfg<ip>} | {$cfg<mode>}       | {$cfg<wg>}             | {$cfg<tunnel>} | {$status-vpn} | {$status-ssh} | {$ssh-key} | {$last-check} |");
    }

    my $content =
        "# Nodes Overview (Network Status)\n\n" ~
        "| Node | Name          | OS           | IP             | Mode       | Primär WG IP       | Sekundär/SSH Tunnel | StatusVPN | StatusSSH | SSH Key (Deployed) | Letzter Check       |\n" ~
        "|------|---------------|--------------|----------------|------------|--------------------|---------------------|-----------|-----------|---------------------|---------------------|\n" ~
        @rows.join("\n") ~
        "\n\n" ~
        "> 💡 **Legende:** \n" ~
        "> - **Primär WG IP**: Die WireGuard-VPN-IP des Nodes\n" ~
        "> - **Sekundär/SSH Tunnel**: Fallback-Mechanismus (z. B. Reverse-Tunnel)\n" ~
        "> - **StatusVPN**: Verbunden über OpenClaw/WireGuard\n" ~
        "> - **StatusSSH**: SSH-Zugriff via Reverse-Tunnel aktiv\n" ~
        "> - **SSH Key (Deployed)**: Zeigt an, ob der Gateway-Schlüssel (`id_ed25519`) auf dem Ziel bereitgestellt ist\n" ~
        "> - Letzter Stand: **{$now} CET**\n\n" ~
        "*Größe: ~1.8 KB | Automatisch aktualisiert via `update-nodes-report.js`*";

    try {
        $dashboard-path.spurt($content, :encoding<utf8>);
        say "{%C<green>}✅ Dashboard aktualisiert:{%C<reset>} $dashboard-path";

        CATCH {
            default {
                note "{%C<red>}❌ Fehler beim Schreiben der Datei:{%C<reset>} $_";
            }
        }
    }
}

say "{%C<blue>}🔄 Aktualisiere Nodes-Übersicht...{%C<reset>}";
my $nodes = get-node-status();
update-dashboard($nodes);
