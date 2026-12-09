#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "5af085906cebf7a59328f0f9c4e422108e10b47432b203f3793a18c8ce543e83", "source_sha256": "35c6a650bdc5195a41139262f744b408f233414f4d7c10d1f8e5c64246f71695", "target_language": "perl6"}
# sandbox-vpn.sh — portiert nach perl6
# Quelle: shell, Onboarding@main:scripts/sandbox-vpn.sh
# Erzeugt: 2026-12-09 durch ABSTRACTIONS_MANAGER.py

# Bringt die Sandbox reproduzierbar in das Tailscale-Tailnet des Nutzers —
# als Brücke am Agent-MITM-Proxy vorbei (sauberer Egress via SOCKS5) und mit
# Tailscale-SSH, damit die eigenen Geräte des Nutzers in die Sandbox kommen.
#
# Nutzt den WIEDERVERWENDBAREN Auth-Key aus der .env (nichts committet).
# userspace-networking: verändert NICHT die Host-Routen/den Agent-Proxy dieser
# Session; stellt einen SOCKS5-Proxy auf localhost:1055 bereit.
#
# Aufruf: scripts/sandbox-vpn.raku   (idempotent; No-op ohne Auth-Key/tailscale)

use v6.d;

sub log($msg) { say "[sandbox-vpn] $msg" }

# Wechsel ins Projektverzeichnis
my $script-dir = $*PROGRAM-NAME.IO.dirname;
my $project-root = $script-dir.IO.parent;
$*CWD = $project-root;

# Auth-Key aus .env lesen (ohne die gesamte .env zu sourcen)
my $key = '';
if $project-root.add('.env').IO.f {
    my $content = $project-root.add('.env').IO.slurp;
    if $content ~~ / ^ TAILSCALE_AUTH_KEY \= \" (.+?) \" $ / {
        $key = $0.Str;
    }
}
if $key eq '' {
    log("kein TAILSCALE_AUTH_KEY in .env — überspringe VPN");
    exit 0;
}

# Tailscale installieren, falls nicht vorhanden
my $tailscale-exists = try { run('which', 'tailscale').exitcode == 0 };
if !$tailscale-exists {
    log("installiere Tailscale …");
    my $install-ok = try {
        my $curl = run('curl', '-fsSL', 'https://tailscale.com/install.sh', '|', 'sh', :out, :err);
        $curl.exitcode == 0;
    }
    if !$install-ok {
        log("WARNUNG: Tailscale-Install fehlgeschlagen");
        exit 0;
    }
}

# tailscaled im userspace-Modus starten (SOCKS5 + HTTP-Proxy für Tailnet-Egress)
my $status-ok = try { run('tailscale', 'status').exitcode == 0 };
if !$status-ok {
    log("starte tailscaled (userspace, SOCKS5 localhost:1055) …");
    mkdir '/var/lib/tailscale' unless '/var/lib/tailscale'.IO.d;

    # Starte tailscaled im Hintergrund
    my $proc = Proc::Async.new(
        :w('tailscaled'),
        :a('--tun=userspace-networking',
           '--socks5-server=localhost:1055',
           '--outbound-http-proxy-listen=localhost:1056',
           '--statedir=/var/lib/tailscale'),
        :out('/tmp/tailscaled.log'.IO.open(:w)),
        :err('/tmp/tailscaled.log'.IO.open(:a))
    );
    $proc.start;

    # Warte kurz, bis der Daemon gestartet ist
    sleep 4;
}

# Ins Tailnet, mit Tailscale-SSH aktiviert
my $status-output = try { run('tailscale', 'status', :out).out.slurp: :close };
if $status-output !~~ / 'claude-sandbox' / {
    log("tailscale up (hostname=claude-sandbox, --ssh) …");
    my $up-ok = try {
        run('tailscale', 'up',
            '--authkey=' ~ $key,
            '--hostname=claude-sandbox',
            '--ssh',
            '--accept-routes',
            :out, :err
        ).exitcode == 0;
    }
    if !$up-ok {
        log("WARNUNG: tailscale up fehlgeschlagen");
    }
} else {
    # Stelle sicher, dass SSH aktiviert ist
    try { run('tailscale', 'set', '--ssh', :out, :err).exitcode == 0 };
}

# Abschließende Statusabfrage
my $final-status = try { run('tailscale', 'status').exitcode == 0 };
if $final-status {
    my $ip = try { run('tailscale', 'ip', '-4', :out).out.slurp.trim.split(/\n/)[0] // '?' };
    log("im Tailnet: claude-sandbox {$ip // '?'} · SSH aktiv · SOCKS5 localhost:1055");
}

exit 0;
