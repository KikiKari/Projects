#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "af14774afafdb7b413552769dd74d6a6437bf0c377704602638e36190a9cf3ac", "source_sha256": "cb7e96de4df6c3d99fc312df6c72552241d20087b9d97b885f58f93f9973f873", "target_language": "perl5"}
# update-nodes-report.js — portiert nach perl5
# Quelle: javascript, OpenClaw@gateway1:scripts/update-nodes-report.js
# auch in: OpenClaw@gateway2:scripts/update-nodes-report.js
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use utf8;
use open qw(:std :encoding(UTF-8));

use FindBin qw($RealBin);
use File::Spec;
use JSON::PP qw(decode_json);
use IPC::Open3;
use IO::Select;
use POSIX qw(strftime);
use Scalar::Util qw(looks_like_number);
use Symbol qw(gensym);

my $DASHBOARD_PATH = File::Spec->catfile($RealBin, '..', 'dashboards', 'nodes-overview.md');

my %C = (
    green  => "\x1b[32m",
    yellow => "\x1b[33m",
    red    => "\x1b[31m",
    blue   => "\x1b[34m",
    reset  => "\x1b[0m",
);

sub get_node_status {
    my ($stdout, $stderr) = ('', '');
    my ($out_fh, $err_fh);
    my $pid;

    eval {
        $err_fh = gensym();
        $pid = open3(undef, $out_fh, $err_fh, 'openclaw', 'nodes', 'status', '--json');

        my $selector = IO::Select->new($out_fh, $err_fh);
        my %targets = (
            fileno($out_fh) => \$stdout,
            fileno($err_fh) => \$stderr,
        );

        while (my @ready = $selector->can_read()) {
            for my $fh (@ready) {
                my $buffer = '';
                my $count = sysread($fh, $buffer, 8192);
                if (!defined($count) || $count == 0) {
                    $selector->remove($fh);
                    close($fh);
                    next;
                }
                ${$targets{fileno($fh)}} .= $buffer;
            }
        }

        waitpid($pid, 0);
        die "Command failed: openclaw nodes status --json\n$stderr" if $? != 0;
    };

    if ($@) {
        my $message = $@;
        $message =~ s/\s+\z//;
        print STDERR "$C{red}❌ Fehler beim Abrufen des Node-Status:$C{reset} $message\n";
        return [];
    }

    my $nodes;
    eval {
        $nodes = decode_json($stdout);
        1;
    } or do {
        my $message = $@ || 'Ungültige JSON-Ausgabe';
        $message =~ s/\s+\z//;
        print STDERR "$C{red}❌ Fehler beim Abrufen des Node-Status:$C{reset} $message\n";
        return [];
    };

    return $nodes;
}

sub format_date {
    my ($epoch, $timezone) = @_;
    return 'Invalid Date' unless defined $epoch && looks_like_number($epoch);

    my $had_tz = exists $ENV{TZ};
    my $old_tz = $ENV{TZ};
    $ENV{TZ} = $timezone if defined $timezone;
    POSIX::tzset();

    my $formatted = strftime('%d.%m.%Y, %H:%M:%S', localtime($epoch));

    if (defined $timezone) {
        if ($had_tz) {
            $ENV{TZ} = $old_tz;
        } else {
            delete $ENV{TZ};
        }
        POSIX::tzset();
    }

    return $formatted;
}

sub update_dashboard {
    my ($nodes) = @_;

    my $now = format_date(time(), 'Europe/Berlin');

    # Manuelle Ergänzung statischer Konfigurationen (da nicht alle Infos über CLI)
    my @node_config = (
        { id => '1', name => 'Gateway',       os => 'Ubuntu 22.04', ip => '152.53.145.65', wg => '10.10.0.1', tunnel => '–',          mode => 'Gateway' },
        { id => '2', name => 'Netcup Server', os => 'Ubuntu 22.04', ip => '78.46.123.10',  wg => '10.10.0.2', tunnel => '–',          mode => 'Node' },
        { id => '3', name => 'xNetX VPS',     os => 'Debian 11',    ip => '5.45.105.20',   wg => '–',        tunnel => 'Port 18794', mode => 'Node' },
        { id => '4', name => 'Webhosting',    os => 'Shared Linux', ip => '–',             wg => '–',        tunnel => '–',          mode => '–' },
        { id => '5', name => 'Redmi Note 11', os => 'Android',      ip => '–',             wg => '10.10.0.5', tunnel => '–',          mode => 'Node' },
        { id => '6', name => 'Lenovo (Win)',  os => 'Windows 11',   ip => '–',             wg => '–',        tunnel => '–',          mode => 'Node' },
    );

    my @rows;
    for my $cfg (@node_config) {
        my $node;
        if (ref($nodes) eq 'ARRAY') {
            my ($first_name) = split / /, $cfg->{name};
            for my $candidate (@{$nodes}) {
                next unless ref($candidate) eq 'HASH';
                my $id_match = defined($candidate->{nodeId}) && !ref($candidate->{nodeId}) && $candidate->{nodeId} eq $cfg->{id};
                my $name_match = defined($candidate->{name}) && !ref($candidate->{name}) && index($candidate->{name}, $first_name) >= 0;
                if ($id_match || $name_match) {
                    $node = $candidate;
                    last;
                }
            }
        }

        my $status_vpn = $node
            ? (defined($node->{status}) && $node->{status} eq 'paired' ? '✅' : '🔴')
            : '⚠️';
        my $status_ssh = $cfg->{tunnel} ne '–' ? '✅' : '❌';

        my $ssh_key = $cfg->{id} eq '2' || $cfg->{id} eq '3'
            ? '❌ (Pending)'
            : $cfg->{id} eq '1'
                ? 'Local (id_ed25519)'
                : '❌';

        my $last_check = '–';
        if ($node) {
            my $last_seen = $node->{lastSeen};
            if (defined $last_seen && !ref($last_seen) && looks_like_number($last_seen)) {
                $last_check = format_date($last_seen * 1000, undef);
            } elsif (defined $last_seen && !ref($last_seen) && $last_seen eq '') {
                $last_check = format_date(0, undef);
            } else {
                $last_check = 'Invalid Date';
            }
        }

        push @rows, "| $cfg->{id}    | $cfg->{name} | $cfg->{os} | $cfg->{ip} | $cfg->{mode}       | $cfg->{wg}             | $cfg->{tunnel} | $status_vpn | $status_ssh | $ssh_key | $last_check |";
    }

    my $content = "# Nodes Overview (Network Status)\n\n"
        . "| Node | Name          | OS           | IP             | Mode       | Primär WG IP       | Sekundär/SSH Tunnel | StatusVPN | StatusSSH | SSH Key (Deployed) | Letzter Check       |\n"
        . "|------|---------------|--------------|----------------|------------|--------------------|---------------------|-----------|-----------|---------------------|---------------------|\n"
        . join("\n", @rows) . "\n\n"
        . "> 💡 **Legende:** \n"
        . "> - **Primär WG IP**: Die WireGuard-VPN-IP des Nodes\n"
        . "> - **Sekundär/SSH Tunnel**: Fallback-Mechanismus (z. B. Reverse-Tunnel)\n"
        . "> - **StatusVPN**: Verbunden über OpenClaw/WireGuard\n"
        . "> - **StatusSSH**: SSH-Zugriff via Reverse-Tunnel aktiv\n"
        . "> - **SSH Key (Deployed)**: Zeigt an, ob der Gateway-Schlüssel (`id_ed25519`) auf dem Ziel bereitgestellt ist\n"
        . "> - Letzter Stand: **$now CET**\n\n"
        . "*Größe: ~1.8 KB | Automatisch aktualisiert via `update-nodes-report.js`*";

    my $write_ok = eval {
        open my $fh, '>:encoding(UTF-8)', $DASHBOARD_PATH or die "$!";
        print {$fh} $content or die "$!";
        close $fh or die "$!";
        1;
    };

    if ($write_ok) {
        print "$C{green}✅ Dashboard aktualisiert:$C{reset} $DASHBOARD_PATH\n";
    } else {
        my $message = $@ || 'Unbekannter Fehler';
        $message =~ s/\s+\z//;
        print STDERR "$C{red}❌ Fehler beim Schreiben der Datei:$C{reset} $message\n";
    }
}

# Hauptausführung
print "$C{blue}🔄 Aktualisiere Nodes-Übersicht...$C{reset}\n";
my $nodes = get_node_status();
update_dashboard($nodes);
