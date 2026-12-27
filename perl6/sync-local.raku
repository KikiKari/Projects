#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "93cd380d6e363f6131ee48ccae490c232c2f86bd3a489fb078e5f5bf443ec2f6", "source_sha256": "94ca1324b379194574325edaa6a3862182f09ae2d497d1200288dad11f17bde2", "target_language": "perl6"}
# sync-local.sh — portiert nach perl6
# Quelle: shell, Onboarding@main:scripts/sync-local.sh
# Erzeugt: 2026-12-27 durch ABSTRACTIONS_MANAGER.py

# Bash-Äquivalent zu sync-local.ps1 — inkrementeller Git-Sync für den Dev-Stack.
# Nutzung: scripts/sync-local.sh [--branch <name>] [--interval <s>] [--once]

my $branch = 'claude/onboarding-persistent-sandbox-vjfmcx';
my $interval = '20';
my $compose-file = 'docker-compose.dev.yml';
my $once = False;

my @args = @*ARGS;
my $i = 0;

while $i < @args.elems {
    my $option = @args[$i];

    given $option {
        when '--branch' {
            if $i + 1 >= @args.elems {
                note 'Fehlender Wert für --branch';
                exit 1;
            }
            $branch = @args[$i + 1];
            $i += 2;
        }
        when '--interval' {
            if $i + 1 >= @args.elems {
                note 'Fehlender Wert für --interval';
                exit 1;
            }
            $interval = @args[$i + 1];
            $i += 2;
        }
        when '--once' {
            $once = True;
            $i++;
        }
        default {
            note "Unbekannte Option: $option";
            exit 1;
        }
    }
}

my $root = $*PROGRAM.absolute.parent.parent;
chdir $root;

sub log-line(Str $message) {
    my $now = DateTime.now;
    $*OUT.say(sprintf('[%02d:%02d:%02d] %s', $now.hour, $now.minute, $now.second.Int, $message));
}

sub run-status(*@command) {
    my $proc = run(|@command);
    $proc.exitcode // 0
}

sub run-checked(*@command) {
    my $status = run-status(|@command);
    exit $status if $status != 0;
}

sub run-output-checked(*@command) {
    my $proc = run(|@command, :out);
    my $output = $proc.out.slurp;
    my $status = $proc.exitcode // 0;
    exit $status if $status != 0;
    $output.sub(/\n+$/, '')
}

sub run-suppress-stderr(*@command) {
    my $proc = run(|@command, :err);
    $proc.err.slurp;
    ($proc.exitcode // 0) == 0
}

sub compose(*@command) {
    my $status = run-status('docker', 'compose', '-f', $compose-file, |@command);
    if $status != 0 {
        log-line("WARNUNG: docker compose {@command.join(' ')} fehlgeschlagen");
    }
}

my $current = run-output-checked('git', 'rev-parse', '--abbrev-ref', 'HEAD');

if $current ne $branch {
    log-line("Wechsle von '$current' auf '$branch' …");
    run-checked('git', 'fetch', 'origin', $branch);

    unless run-suppress-stderr('git', 'switch', $branch) {
        run-checked('git', 'switch', '-c', $branch, '--track', "origin/$branch");
    }
}

log-line("Sync aktiv: origin/$branch -> $*CWD (Intervall {$interval}s, Compose: $compose-file)");

loop {
    my $fetch-status = run-status('git', 'fetch', 'origin', $branch, '--quiet');

    if $fetch-status != 0 {
        log-line("Fetch fehlgeschlagen (Netzwerk?) — nächster Versuch in {$interval}s");
    }
    else {
        my $local-rev = run-output-checked('git', 'rev-parse', 'HEAD');
        my $remote-rev = run-output-checked('git', 'rev-parse', "origin/$branch");

        if $local-rev ne $remote-rev {
            my $is-ancestor = run-status('git', 'merge-base', '--is-ancestor', $local-rev, $remote-rev) == 0;

            if !$is-ancestor {
                log-line("ACHTUNG: Lokaler Stand von origin/$branch abgewichen — kein automatischer Merge, bitte manuell auflösen.");
            }
            else {
                my $changed = run-output-checked('git', 'diff', '--name-only', "$local-rev..$remote-rev");
                run-checked('git', 'merge', '--ff-only', $remote-rev, '--quiet');

                my $file-count = $changed.chars == 0
                    ?? 1
                    !! $changed.split("\n").elems;

                log-line("Aktualisiert {$local-rev.substr(0, 7)} -> {$remote-rev.substr(0, 7)} ($file-count Datei(en))");

                my @changed = $changed.split("\n");
                my $needs-none = True;

                if @changed.grep(* eq $compose-file) {
                    log-line('Compose-Datei geändert — erzeuge Dev-Stack neu …');
                    compose('up', '-d');
                    $needs-none = False;
                }

                if @changed.grep({ $_ eq 'backend/Dockerfile' || $_ ~~ /^backend\/requirements.*\.txt$/ }) {
                    log-line('Backend-Dependencies/Dockerfile geändert — baue nur das Backend neu …');
                    compose('up', '-d', '--build', 'backend');
                    $needs-none = False;
                }

                if @changed.grep({ $_ eq 'package.json' || $_ eq 'package-lock.json' }) {
                    log-line('Frontend-Dependencies geändert — starte Frontend neu (npm install läuft im Container) …');
                    compose('restart', 'frontend');
                    $needs-none = False;
                }

                if $needs-none {
                    log-line('Nur Quellcode/Assets — Hot-Reload übernimmt, kein Build nötig.');
                }
            }
        }
    }

    last if $once;
    run-checked('sleep', $interval);
}
