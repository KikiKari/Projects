#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "888035528f2d0a32fb4dede6325680748a5421e0fb081d5246e1437c762de1f0", "source_sha256": "7b2c2cb6fd7efb0ae2db61fbe33805abf06e72ace6dee56ecc1c14b6e6bcf9cf", "target_language": "perl6"}
# sandbox-setup.sh — portiert nach perl6
# Quelle: shell, Onboarding@main:scripts/sandbox-setup.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

use v6;

# Provisioniert die Claude-Code-Sandbox (Remote-Umgebung) reproduzierbar:
#   - Node-Dependencies (Frontend, npm)
#   - Python-Dependencies (Backend inkl. pytest)
#   - Medien-Tools: ffmpeg, ImageMagick, GIMP, Blender headless (apt) —
#     Fehlschlag blockiert die Session nicht; --skip-heavy laesst GIMP/Blender aus
# Idempotent: bereits Vorhandenes wird uebersprungen; der Container-Cache der
# Umgebung macht die apt-Installation zum Einmal-Aufwand.

my $SKIP_HEAVY = @*ARGS[0] eq '--skip-heavy' ?? 1 !! 0;

my $APT_UPDATED = 0;

sub MAIN() {
    chdir $*PROGRAM.parent(2).Str;
    
    log("Node-Dependencies (npm install) …");
    if run('npm', 'install', '--no-audit', '--no-fund', :!out, :!err).exitcode != 0 {
        log("FEHLER: npm install fehlgeschlagen");
        exit 1;
    }
    
    log("Python-Dependencies (backend/requirements-dev.txt) …");
    if run('pip3', 'install', '--quiet', '-r', 'backend/requirements-dev.txt', :!out, :!err).exitcode != 0 {
        log("FEHLER: pip install fehlgeschlagen");
        exit 1;
    }
    
    apt-install('ffmpeg', 'ffmpeg');
    apt-install('imagemagick', 'convert');
    
    if $SKIP_HEAVY == 0 {
        apt-install('gimp', 'gimp');
        apt-install('blender', 'blender');
    }
    
    # Visual QA: echtes Google Chrome (H.264/AAC-Codecs → Videos sichtbar; der
    # Playwright-Bundle-Chromium hat keine proprietären Codecs), Xvfb (headed-Läufe
    # für echte Web-Logins) und NSS-Tools, um die Proxy-CA in Chromes Trust-Store zu
    # importieren. Ohne all das: Videos schwarz bzw. TLS-Fehler beim externen Surfen.
    apt-install('xvfb', 'Xvfb');
    apt-install('x11-utils', 'xdpyinfo');
    apt-install('libnss3-tools', 'certutil');
    
    unless run('which', 'google-chrome-stable', :!out, :!err).exitcode == 0 {
        log("Installiere Google Chrome Stable …");
        my $TMPDEB = "/tmp/" ~ (rand * 1000000).Int ~ ".deb";
        if run('curl', '-fsSL', '-o', $TMPDEB, 'https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb', :!out, :!err).exitcode == 0 {
            if run('apt-get', 'install', '-y', '-qq', $TMPDEB, :!out, :!err).exitcode == 0 {
                my $chrome-version = run('google-chrome-stable', '--version', :out).out.slurp.chomp;
                log("Chrome installiert: $chrome-version");
            } else {
                log("WARNUNG: Chrome-Installation fehlgeschlagen");
            }
        } else {
            log("WARNUNG: Chrome-Download fehlgeschlagen (Netzwerk-Policy?)");
        }
        unlink $TMPDEB if $TMPDEB.IO.e;
    }
    
    # Proxy-CA in Chromes NSS-DB, damit externes HTTPS ohne Zertifikatsfehler läuft.
    if run('which', 'certutil', :!out, :!err).exitcode == 0 and '/root/.ccr/ca-bundle.crt'.IO.e {
        run('mkdir', '-p', "$*HOME/.pki/nssdb", :!out, :!err);
        run('certutil', '-d', "sql:$*HOME/.pki/nssdb", '-N', '--empty-password', :!out, :!err);
        my $cert-list = run('certutil', '-d', "sql:$*HOME/.pki/nssdb", '-L', :out).out.slurp;
        unless $cert-list ~~ /'ccr-proxy-ca'/ {
            run('certutil', '-d', "sql:$*HOME/.pki/nssdb", '-A', '-t', 'C,,', '-n', 'ccr-proxy-ca', '-i', '/root/.ccr/ca-bundle.crt', :!out, :!err);
            log("Proxy-CA in Chrome-NSS-Store importiert");
        }
    }
    
    # Playwright-Node-Module ins Projekt verlinken (visual-qa.mjs / browser-session.mjs).
    if 'node_modules'.IO.d and not 'node_modules/playwright'.IO.e {
        if run('which', 'npm', :!out, :!err).exitcode == 0 {
            if run('npm', 'install', '--no-audit', '--no-fund', '--no-save', 'playwright', :!out, :!err).exitcode == 0 {
                log("Playwright (Node) installiert");
            } else {
                log("WARNUNG: Playwright-npm-Install fehlgeschlagen");
            }
        }
    }
    
    # Git-Push-Weg: Der Session-Git-Proxy (origin) ist read-only. Pushes laufen
    # direkt zu github.com mit dem Nutzer-PAT (GH_ACCESS_TOKEN aus Umgebungs-Env
    # oder .env, geliefert vom Credential-Helper — kein Secret in der Git-Config).
    if run('git', 'rev-parse', '--is-inside-work-tree', :!out, :!err).exitcode == 0 {
        run('git', 'config', 'credential.https://x-access-token@github.com.helper', "!" ~ $*CWD ~ '/.claude/git-credential-pat.sh', :!out, :!err);
        run('git', 'remote', 'set-url', '--push', 'origin', 'https://x-access-token@github.com/KikiKari/Onboarding.git', :!out, :!err);
        log("Git-Push-Route: direkt zu github.com (PAT via Credential-Helper)");
    }
    
    # Docker-Daemon fuer Dev-Compose-Verifikation in der Sandbox.
    # Docker-Hub-Blobs (cloudfront.docker.com) sind von der Netz-Policy blockiert —
    # mirror.gcr.io liefert die Library-Images. Container brauchen zusaetzlich die
    # Proxy-CA (siehe docker-compose.sandbox.yml).
    if run('which', 'dockerd', :!out, :!err).exitcode == 0 and run('docker', 'info', :!out, :!err).exitcode != 0 {
        log("Starte Docker-Daemon (Registry-Mirror: mirror.gcr.io) …");
        run('mkdir', '-p', '/etc/docker', :!out, :!err);
        unless '/etc/docker/daemon.json'.IO.e {
            spurt('/etc/docker/daemon.json', '{"registry-mirrors":["https://mirror.gcr.io"]}');
        }
        
        # Start docker daemon in background
        start {
            run('dockerd', :!out, :!err);
        }
        
        # Wait for docker to start
        for 1..15 {
            if run('docker', 'info', :!out, :!err).exitcode == 0 {
                last;
            }
            sleep 1;
        }
        
        if run('docker', 'info', :!out, :!err).exitcode == 0 {
            log("Docker-Daemon laeuft");
        } else {
            log("WARNUNG: Docker-Daemon nicht gestartet");
        }
    }
    
    log("Fertig. Versionen:");
    my $node-version = run('node', '--version', :out).out.slurp.chomp;
    say "[sandbox-setup]   node $node-version";
    
    my $python-version = run('python3', '--version', :out).out.slurp.chomp;
    say "[sandbox-setup]   $python-version";
    
    if run('which', 'ffmpeg', :!out, :!err).exitcode == 0 {
        my $ffmpeg-version = run('ffmpeg', '-version', :out).out.slurp.lines[0];
        say "[sandbox-setup]   $ffmpeg-version";
    }
    
    if run('which', 'convert', :!out, :!err).exitcode == 0 {
        my $convert-version = run('convert', '-version', :out).out.slurp.lines[0];
        say "[sandbox-setup]   $convert-version";
    }
    
    if run('which', 'gimp', :!out, :!err).exitcode == 0 {
        my $gimp-version = run('gimp', '--version', :out).out.slurp.lines[0];
        say "[sandbox-setup]   $gimp-version";
    }
    
    if run('which', 'blender', :!out, :!err).exitcode == 0 {
        my $blender-version = run('blender', '--version', :out).out.slurp.lines[0];
        say "[sandbox-setup]   $blender-version";
    }
    
    exit 0;
}

sub log($msg) {
    say "[sandbox-setup] $msg";
}

sub apt-install($pkg, $bin) {
    if run('which', $bin, :!out, :!err).exitcode == 0 {
        my $version-output = run($bin, '-version', :out, :err).out.slurp.lines[0] // '';
        log("$pkg bereits vorhanden ($version-output)");
        return;
    }
    
    log("Installiere $pkg …");
    
    if $APT_UPDATED == 0 {
        %*ENV<DEBIAN_FRONTEND> = 'noninteractive';
        if run('apt-get', 'update', '-qq', :!out, :!err).exitcode == 0 {
            $APT_UPDATED = 1;
        }
    }
    
    %*ENV<DEBIAN_FRONTEND> = 'noninteractive';
    if run('apt-get', 'install', '-y', '-qq', $pkg, :!out, :!err).exitcode != 0 {
        log("WARNUNG: $pkg konnte nicht installiert werden (Netzwerk-Policy?) — Medien-Schritte ggf. eingeschraenkt");
    }
}
