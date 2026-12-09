#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "63bde465ad3b93ce9450724252c76a0cfbc8f8e2ac5eb0ddde98f24034a84bc1", "source_sha256": "7b2c2cb6fd7efb0ae2db61fbe33805abf06e72ace6dee56ecc1c14b6e6bcf9cf", "target_language": "perl5"}
# sandbox-setup.sh — portiert nach perl5
# Quelle: shell, Onboarding@main:scripts/sandbox-setup.sh
# Erzeugt: 2026-12-09 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use File::Basename;
use File::Temp qw(tempfile);
use File::Path qw(make_path remove_tree);
use Cwd qw(abs_path getcwd);
use IPC::Open2;
use POSIX qw(strftime);

# Provisioniert die Claude-Code-Sandbox (Remote-Umgebung) reproduzierbar:
#   - Node-Dependencies (Frontend, npm)
#   - Python-Dependencies (Backend inkl. pytest)
#   - Medien-Tools: ffmpeg, ImageMagick, GIMP, Blender headless (apt) —
#     Fehlschlag blockiert die Session nicht; --skip-heavy laesst GIMP/Blender aus
# Idempotent: bereits Vorhandenes wird uebersprungen; der Container-Cache der
# Umgebung macht die apt-Installation zum Einmal-Aufwand.

my $SKIP_HEAVY = 0;
$SKIP_HEAVY = 1 if @ARGV && $ARGV[0] eq '--skip-heavy';

my $base_dir = dirname(abs_path($0)) . '/..';
chdir($base_dir) or die "Konnte nicht in Verzeichnis '$base_dir' wechseln: $!";

sub log_msg {
    my ($msg) = @_;
    print "[sandbox-setup] $msg\n";
}

log_msg("Node-Dependencies (npm install) …");
my $npm_ret = system('npm', 'install', '--no-audit', '--no-fund');
if ($npm_ret != 0) {
    log_msg("FEHLER: npm install fehlgeschlagen");
    exit 1;
}

log_msg("Python-Dependencies (backend/requirements-dev.txt) …");
my $pip_ret = system('pip3', 'install', '--quiet', '-r', 'backend/requirements-dev.txt');
if ($pip_ret != 0) {
    log_msg("FEHLER: pip install fehlgeschlagen");
    exit 1;
}

my $APT_UPDATED = 0;

sub apt_install {
    my ($pkg, $bin) = @_;
    
    # Prüfen, ob das Binärprogramm existiert
    my $cmd = "command -v $bin >/dev/null 2>&1";
    my $ret = system('bash', '-c', $cmd);
    if ($ret == 0) {
        # Version ausgeben
        my $version_cmd = "$bin -version 2>&1 | head -1";
        my $version_output = `bash -c '$version_cmd' 2>/dev/null`;
        chomp $version_output;
        $version_output = '' if !defined $version_output;
        log_msg("$pkg bereits vorhanden ($version_output)");
        return 1;
    }

    log_msg("Installiere $pkg …");
    if (!$APT_UPDATED) {
        my $update_cmd = 'DEBIAN_FRONTEND=noninteractive apt-get update -qq';
        $APT_UPDATED = (system('bash', '-c', $update_cmd) == 0) ? 1 : 0;
    }

    my $install_cmd = "DEBIAN_FRONTEND=noninteractive apt-get install -y -qq $pkg >/dev/null";
    my $install_ret = system('bash', '-c', $install_cmd);
    if ($install_ret != 0) {
        log_msg("WARNUNG: $pkg konnte nicht installiert werden (Netzwerk-Policy?) — Medien-Schritte ggf. eingeschraenkt");
        return 0;
    }
    return 1;
}

apt_install('ffmpeg', 'ffmpeg');
apt_install('imagemagick', 'convert');
if (!$SKIP_HEAVY) {
    apt_install('gimp', 'gimp');
    apt_install('blender', 'blender');
}

# Visual QA: echtes Google Chrome (H.264/AAC-Codecs → Videos sichtbar; der
# Playwright-Bundle-Chromium hat keine proprietären Codecs), Xvfb (headed-Läufe
# für echte Web-Logins) und NSS-Tools, um die Proxy-CA in Chromes Trust-Store zu
# importieren. Ohne all das: Videos schwarz bzw. TLS-Fehler beim externen Surfen.
apt_install('xvfb', 'Xvfb');
apt_install('x11-utils', 'xdpyinfo');
apt_install('libnss3-tools', 'certutil');

if (system('command -v google-chrome-stable >/dev/null 2>&1') != 0) {
    log_msg("Installiere Google Chrome Stable …");
    my ($tmpfh, $tmpdeb) = tempfile(SUFFIX => '.deb', UNLINK => 0);
    close $tmpfh;
    my $curl_cmd = "curl -fsSL -o '$tmpdeb' https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb";
    my $curl_ret = system('bash', '-c', $curl_cmd);
    if ($curl_ret == 0) {
        my $install_cmd = "DEBIAN_FRONTEND=noninteractive apt-get install -y -qq '$tmpdeb' >/dev/null 2>&1";
        my $install_ret = system('bash', '-c', $install_cmd);
        if ($install_ret == 0) {
            my $version_cmd = 'google-chrome-stable --version 2>/dev/null';
            my $version = `bash -c '$version_cmd'`;
            chomp $version;
            $version = '' if !defined $version;
            log_msg("Chrome installiert: $version");
        } else {
            log_msg("WARNUNG: Chrome-Installation fehlgeschlagen");
        }
    } else {
        log_msg("WARNUNG: Chrome-Download fehlgeschlagen (Netzwerk-Policy?)");
    }
    unlink $tmpdeb;
}

# Proxy-CA in Chromes NSS-DB, damit externes HTTPS ohne Zertifikatsfehler läuft.
if (system('command -v certutil >/dev/null 2>&1') == 0 && -f '/root/.ccr/ca-bundle.crt') {
    my $nssdb_path = "$ENV{HOME}/.pki/nssdb";
    make_path($nssdb_path, { mode => 0700 });

    # NSS-Datenbank initialisieren
    system('bash', '-c', "certutil -d sql:\"$nssdb_path\" -N --empty-password 2>/dev/null") == 0 or 1;

    # Prüfen, ob CA bereits importiert ist
    my $cert_list = `certutil -d sql:"$nssdb_path" -L 2>/dev/null`;
    my $has_ca = ($cert_list // '') =~ /ccr-proxy-ca/;

    if (!$has_ca) {
        my $import_cmd = "certutil -d sql:\"$nssdb_path\" -A -t \"C,,\" -n ccr-proxy-ca -i /root/.ccr/ca-bundle.crt 2>/dev/null";
        if (system('bash', '-c', $import_cmd) == 0) {
            log_msg("Proxy-CA in Chrome-NSS-Store importiert");
        }
    }
}

# Playwright-Node-Module ins Projekt verlinken (visual-qa.mjs / browser-session.mjs).
if (-d 'node_modules' && ! -e 'node_modules/playwright') {
    if (system('command -v npm >/dev/null 2>&1') == 0) {
        my $pw_ret = system('npm', 'install', '--no-audit', '--no-fund', '--no-save', 'playwright');
        if ($pw_ret == 0) {
            log_msg("Playwright (Node) installiert");
        } else {
            log_msg("WARNUNG: Playwright-npm-Install fehlgeschlagen");
        }
    }
}

# Git-Push-Weg: Der Session-Git-Proxy (origin) ist read-only. Pushes laufen
# direkt zu github.com mit dem Nutzer-PAT (GH_ACCESS_TOKEN aus Umgebungs-Env
# oder .env, geliefert vom Credential-Helper — kein Secret in der Git-Config).
if (system('git', 'rev-parse', '--is-inside-work-tree') == 0) {
    my $git_creds_helper = "!$(pwd)/.claude/git-credential-pat.sh";
    system('git', 'config', 'credential.https://x-access-token@github.com.helper', $git_creds_helper);
    system('git', 'remote', 'set-url', '--push', 'origin', 'https://x-access-token@github.com/KikiKari/Onboarding.git');
    log_msg("Git-Push-Route: direkt zu github.com (PAT via Credential-Helper)");
}

# Docker-Daemon fuer Dev-Compose-Verifikation in der Sandbox.
# Docker-Hub-Blobs (cloudfront.docker.com) sind von der Netz-Policy blockiert —
# mirror.gcr.io liefert die Library-Images. Container brauchen zusaetzlich die
# Proxy-CA (siehe docker-compose.sandbox.yml).
if (system('command -v dockerd >/dev/null 2>&1') == 0 && system('docker', 'info') != 0) {
    log_msg("Starte Docker-Daemon (Registry-Mirror: mirror.gcr.io) …");
    make_path('/etc/docker', { mode => 0755 });

    my $daemon_json = '/etc/docker/daemon.json';
    if (! -f $daemon_json) {
        open(my $fh, '>', $daemon_json) or die "Konnte $daemon_json nicht schreiben: $!";
        print $fh '{"registry-mirrors":["https://mirror.gcr.io"]}' . "\n";
        close $fh;
    }

    # Docker-Daemon im Hintergrund starten
    open(my $logfh, '>', '/tmp/dockerd.log') or die "Konnte /tmp/dockerd.log nicht öffnen: $!";
    my $pid = fork();
    if ($pid == 0) {
        open(STDOUT, '>&', $logfh) or die "Konnte STDOUT nicht duplizieren: $!";
        open(STDERR, '>&', $logfh) or die "Konnte STDERR nicht duplizieren: $!";
        exec('dockerd') or die "exec('dockerd') fehlgeschlagen: $!";
    }
    close $logfh;

    # Warten bis Docker bereit ist
    my $ready = 0;
    for my $i (1..15) {
        if (system('docker', 'info') == 0) {
            $ready = 1;
            last;
        }
        sleep 1;
    }

    if ($ready) {
        log_msg("Docker-Daemon laeuft");
    } else {
        log_msg("WARNUNG: Docker-Daemon nicht gestartet");
    }
}

log_msg("Fertig. Versionen:");
my $node_ver = `node --version`;
chomp $node_ver;
log_msg("  node $node_ver");

my $py_ver = `python3 --version`;
chomp $py_ver;
log_msg("  $py_ver");

if (system('command -v ffmpeg >/dev/null 2>&1') == 0) {
    my $ffmpeg_ver = `ffmpeg -version 2>/dev/null | head -1`;
    chomp $ffmpeg_ver;
    log_msg("  $ffmpeg_ver");
}

if (system('command -v convert >/dev/null 2>&1') == 0) {
    my $im_ver = `convert -version 2>/dev/null | head -1`;
    chomp $im_ver;
    log_msg("  $im_ver");
}

if (system('command -v gimp >/dev/null 2>&1') == 0) {
    my $gimp_ver = `gimp --version 2>/dev/null | head -1`;
    chomp $gimp_ver;
    log_msg("  $gimp_ver");
}

if (system('command -v blender >/dev/null 2>&1') == 0) {
    my $blender_ver = `blender --version 2>/dev/null | head -1`;
    chomp $blender_ver;
    log_msg("  $blender_ver");
}

exit 0;
