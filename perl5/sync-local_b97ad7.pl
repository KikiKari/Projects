#!/usr/bin/perl
# abstraction-provenance: {"artifact_sha256": "55ee435c1b68692b77875d8eff4b46eeed0e05591411f8aeda43b7443639d91a", "source_sha256": "b97ad7dc26be724af240b4c0c98ec196e729e0702664b99c65e0e3c435a1b5af", "target_language": "perl5"}
# sync-local.ps1 — portiert nach perl5
# Quelle: powershell, Onboarding@main:scripts/sync-local.ps1
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use File::Basename;
use Cwd qw(abs_path);
use Time::HiRes qw(sleep);

# SYNOPSIS
#   Hält den lokalen Dev-Stack (docker-compose.dev.yml) inkrementell mit GitHub synchron.
#
# DESCRIPTION
#   Pollt origin/<Branch> und zieht neue Commits per Fast-Forward. Danach entscheidet
#   der Diff, was nötig ist:
#     - nur Quellcode geändert            -> nichts tun, Hot-Reload übernimmt
#     - package.json / package-lock.json  -> Frontend-Container neu starten
#                                            (Entrypoint installiert Dependencies nur
#                                            bei geändertem Lockfile-Hash nach)
#     - backend/Dockerfile, requirements* -> Backend-Image gezielt neu bauen
#     - docker-compose.dev.yml            -> Dev-Stack neu erzeugen
#   Es wird nie „blind" der ganze Branch neu gebaut.
#
# EXAMPLE
#   perl scripts/sync-local.pl                # Dauerbetrieb, 20-s-Intervall
#   perl scripts/sync-local.pl --once         # genau ein Sync-Durchlauf
#   perl scripts/sync-local.pl --branch main  # anderen Branch verfolgen

my $branch = "claude/onboarding-persistent-sandbox-vjfmcx";
my $interval_seconds = 20;
my $compose_file = "docker-compose.dev.yml";
my $once = 0;

# Parameterverarbeitung
for (my $i = 0; $i < @ARGV; $i++) {
    if ($ARGV[$i] eq '--branch') {
        $branch = $ARGV[++$i];
    } elsif ($ARGV[$i] eq '--interval') {
        $interval_seconds = int($ARGV[++$i]);
    } elsif ($ARGV[$i] eq '--compose-file') {
        $compose_file = $ARGV[++$i];
    } elsif ($ARGV[$i] eq '--once') {
        $once = 1;
    }
}

# Repository-Wurzel bestimmen
my $script_dir = dirname(abs_path($0));
my $repo_root = dirname($script_dir);
chdir $repo_root or die "Konnte nicht in Repo-Wurzel wechseln: $!";

sub log_msg {
    my ($msg) = @_;
    my ($sec,$min,$hour,$mday,$mon,$year) = localtime();
    printf "[%02d:%02d:%02d] %s\n", $hour, $min, $sec, $msg;
}

sub invoke_compose {
    my (@compose_args) = @_;
    my $cmd = "docker compose -f $compose_file " . join(' ', @compose_args);
    system($cmd);
    if ($? == -1) {
        log_msg "WARNUNG: $cmd konnte nicht ausgeführt werden: $!";
    } elsif ($? & 127) {
        log_msg sprintf("WARNUNG: $cmd wurde beendet durch Signal %d", $? & 127);
    } elsif ($? != 0) {
        log_msg sprintf("WARNUNG: $cmd fehlgeschlagen (Exit %d)", $? >> 8);
    }
}

# Sicherstellen, dass der Ziel-Branch ausgecheckt ist.
my $current = `git rev-parse --abbrev-ref HEAD`;
chomp $current;
if ($current ne $branch) {
    log_msg "Wechsle von '$current' auf '$branch' …";
    system("git fetch origin $branch");
    system("git switch $branch 2>/dev/null");
    if ($? != 0) {
        system("git switch -c $branch --track origin/$branch");
        if ($? != 0) {
            die "Branch '$branch' konnte nicht ausgecheckt werden.";
        }
    }
}

log_msg "Sync aktiv: origin/$branch -> $repo_root (Intervall ${interval_seconds}s, Compose: $compose_file)";

while (1) {
    system("git fetch origin $branch --quiet");
    if ($? != 0) {
        log_msg "Fetch fehlgeschlagen (Netzwerk?) — nächster Versuch in ${interval_seconds}s";
    } else {
        my $local = `git rev-parse HEAD`;
        chomp $local;
        my $remote = `git rev-parse origin/$branch`;
        chomp $remote;

        if ($local ne $remote) {
            system("git merge-base --is-ancestor $local $remote");
            if ($? != 0) {
                log_msg "ACHTUNG: Lokaler Stand ist von origin/$branch abgewichen (lokale Commits?). Kein automatischer Merge — bitte manuell auflösen.";
            } else {
                my @changed = split /\n/, `git diff --name-only "$local..$remote"`;
                chomp @changed;
                system("git merge --ff-only $remote --quiet");

                my $count = scalar(@changed);
                log_msg sprintf("Aktualisiert %.7s -> %.7s (%d Datei(en))", $local, $remote, $count);

                my @frontend_deps = grep { $_ eq "package.json" || $_ eq "package-lock.json" } @changed;
                my @backend_image = grep { /^backend\/(Dockerfile|requirements.*\.txt)$/ } @changed;
                my @compose_changed = grep { $_ eq $compose_file } @changed;

                if (@compose_changed) {
                    log_msg "Compose-Datei geändert — erzeuge Dev-Stack neu …";
                    invoke_compose("up", "-d");
                }
                if (@backend_image) {
                    log_msg "Backend-Dependencies/Dockerfile geändert — baue nur das Backend neu …";
                    invoke_compose("up", "-d", "--build", "backend");
                }
                if (@frontend_deps) {
                    log_msg "Frontend-Dependencies geändert — starte Frontend neu (npm install läuft im Container) …";
                    invoke_compose("restart", "frontend");
                }
                if (!@compose_changed && !@backend_image && !@frontend_deps) {
                    log_msg "Nur Quellcode/Assets — Hot-Reload übernimmt, kein Build nötig.";
                }
            }
        }
    }

    if ($once) { last; }
    sleep($interval_seconds);
}
