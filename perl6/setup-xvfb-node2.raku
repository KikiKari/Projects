#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "4fc1cf6a2f2b4940b54f69898a0eb94cfdb07eeaa9dd3b7143778c8268fafbad", "source_sha256": "580708ba8136a21db9caeff52911141c9a4f2ed6daed6f9b9dacaaf4beae3f0b", "target_language": "perl6"}
# setup-xvfb-node2.sh — portiert nach perl6
# Quelle: shell, OpenClaw@gateway1:scripts/setup-xvfb-node2.sh
# auch in: OpenClaw@gateway2:scripts/setup-xvfb-node2.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

# Xvfb Setup für Node 2 (Netcup VPS)
# Erstellt: 2026-04-09

use v6;

sub run-or-die($command, $description) {
    say "Running: $description";
    my $proc = run($command, :out, :err);
    if $proc.exitcode != 0 {
        die "Fehler bei: $description\n";
    }
    return $proc;
}

sub MAIN() {
    say "=== Xvfb + Chromium Setup für Node 2 ===";

    # Update & Install
    run-or-die(<sudo apt-get update>, "apt-get update");
    run-or-die((
        "sudo", "apt-get", "install", "-y",
        "xvfb",
        "chromium-browser",
        "chromium-chromedriver",
        "fonts-liberation",
        "libappindicator3-1",
        "libasound2",
        "libatk-bridge2.0-0",
        "libatk1.0-0",
        "libcups2",
        "libgtk-3-0",
        "libnspr4",
        "libnss3",
        "libxss1",
        "xdg-utils"
    ), "Installation der benötigten Pakete");

    # Xvfb Systemd Service erstellen
    my $service-content = q:to/EOF/;
[Unit]
Description=X Virtual Framebuffer
After=network.target

[Service]
Type=simple
User=openclaw
ExecStart=/usr/bin/Xvfb :99 -screen 0 1920x1080x24 -ac +extension GLX +render -noreset
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF

    my $fh = open("/tmp/xvfb.service", :w);
    $fh.print($service-content);
    $fh.close;
    
    run-or-die(<sudo mv /tmp/xvfb.service /etc/systemd/system/xvfb.service>, 
               "Verschiebe Service-Datei nach /etc/systemd/system/");
    
    # Service aktivieren
    run-or-die(<sudo systemctl daemon-reload>, "systemctl daemon-reload");
    run-or-die(<sudo systemctl enable xvfb>, "Aktiviere xvfb service");
    run-or-die(<sudo systemctl start xvfb>, "Starte xvfb service");

    say "=== Xvfb läuft auf DISPLAY :99 ===";
    
    # Versuche Chromium-Version auszugeben
    my $chromium-proc = run("chromium-browser", "--version", :out, :err);
    if $chromium-proc.exitcode == 0 {
        say $chromium-proc.out.slurp-rest.chomp;
    } else {
        say "Chromium nicht gefunden";
    }

    say "=== Setup abgeschlossen ===";
}
