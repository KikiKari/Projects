#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "24a3ea92602f94f85c82d341e421b63f17526322a19ed5d9db58396d5dee09d7", "source_sha256": "94ca1324b379194574325edaa6a3862182f09ae2d497d1200288dad11f17bde2", "target_language": "perl5"}
# sync-local.sh — portiert nach perl5
# Quelle: shell, Onboarding@main:scripts/sync-local.sh
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;

use File::Basename qw(dirname);
use POSIX qw(strftime);

# Perl-Äquivalent zu sync-local.ps1 — inkrementeller Git-Sync für den Dev-Stack.
# Nutzung: scripts/sync-local.pl [--branch <name>] [--interval <s>] [--once]

my $BRANCH       = "claude/onboarding-persistent-sandbox-vjfmcx";
my $INTERVAL     = 20;
my $COMPOSE_FILE = "docker-compose.dev.yml";
my $ONCE         = 0;

while (@ARGV) {
    my $arg = shift @ARGV;

    if ($arg eq '--branch') {
        die "Option --branch benötigt ein Argument\n" unless @ARGV;
        $BRANCH = shift @ARGV;
    } elsif ($arg eq '--interval') {
        die "Option --interval benötigt ein Argument\n" unless @ARGV;
        $INTERVAL = shift @ARGV;
    } elsif ($arg eq '--once') {
        $ONCE = 1;
    } else {
        print STDERR "Unbekannte Option: $arg\n";
        exit 1;
    }
}

chdir(dirname($0) . "/..") or die "Kann Arbeitsverzeichnis nicht wechseln: $!\n";

sub log_message {
    my ($message) = @_;
    printf "[%s] %s\n", strftime('%H:%M:%S', localtime), $message;
}

sub command_exit_code {
    my ($status) = @_;
    return 127 if $status == -1;
    return ($status & 127) ? 128 + ($status & 127) : ($status >> 8);
}

sub run_command {
    my (@command) = @_;
    system { $command[0] } @command;
    return command_exit_code($?);
}

sub run_checked {
    my (@command) = @_;
    my $status = run_command(@command);
    exit $status if $status != 0;
}

sub capture_command {
    my (@command) = @_;
    open my $pipe, '-|', @command or exit 127;
    local $/;
    my $output = <$pipe>;
    $output = '' unless defined $output;
    close $pipe;
    my $status = command_exit_code($?);
    return ($output, $status);
}

sub capture_checked {
    my (@command) = @_;
    my ($output, $status) = capture_command(@command);
    exit $status if $status != 0;
    $output =~ s/\n+\z//;
    return $output;
}

sub compose {
    my (@arguments) = @_;
    my @command = ('docker', 'compose', '-f', $COMPOSE_FILE, @arguments);
    my $status = run_command(@command);
    log_message('WARNUNG: docker compose ' . join(' ', @arguments) . ' fehlgeschlagen')
        if $status != 0;
}

my $current = capture_checked('git', 'rev-parse', '--abbrev-ref', 'HEAD');

if ($current ne $BRANCH) {
    log_message("Wechsle von '$current' auf '$BRANCH' …");
    run_checked('git', 'fetch', 'origin', $BRANCH);

    my $switch_status;
    {
        open my $saved_stderr, '>&', \*STDERR or die "Kann STDERR nicht sichern: $!\n";
        open STDERR, '>', '/dev/null' or die "Kann /dev/null nicht öffnen: $!\n";
        $switch_status = run_command('git', 'switch', $BRANCH);
        open STDERR, '>&', $saved_stderr or die "Kann STDERR nicht wiederherstellen: $!\n";
    }

    if ($switch_status != 0) {
        run_checked('git', 'switch', '-c', $BRANCH, '--track', "origin/$BRANCH");
    }
}

log_message("Sync aktiv: origin/$BRANCH -> $ENV{PWD} (Intervall ${INTERVAL}s, Compose: $COMPOSE_FILE)");

while (1) {
    my $fetch_status = run_command('git', 'fetch', 'origin', $BRANCH, '--quiet');

    if ($fetch_status != 0) {
        log_message("Fetch fehlgeschlagen (Netzwerk?) — nächster Versuch in ${INTERVAL}s");
    } else {
        my $local_rev  = capture_checked('git', 'rev-parse', 'HEAD');
        my $remote_rev = capture_checked('git', 'rev-parse', "origin/$BRANCH");

        if ($local_rev ne $remote_rev) {
            my $ancestor_status = run_command('git', 'merge-base', '--is-ancestor', $local_rev, $remote_rev);

            if ($ancestor_status != 0) {
                log_message("ACHTUNG: Lokaler Stand von origin/$BRANCH abgewichen — kein automatischer Merge, bitte manuell auflösen.");
            } else {
                my $changed = capture_checked('git', 'diff', '--name-only', "$local_rev..$remote_rev");
                run_checked('git', 'merge', '--ff-only', $remote_rev, '--quiet');

                my $file_count = () = $changed =~ /\n/g;
                $file_count++;
                log_message(sprintf(
                    "Aktualisiert %.7s -> %.7s (%d Datei(en))",
                    $local_rev,
                    $remote_rev,
                    $file_count
                ));

                my $needs_none = 1;

                if ($changed =~ /^docker-compose.dev.yml$/m) {
                    log_message("Compose-Datei geändert — erzeuge Dev-Stack neu …");
                    compose('up', '-d');
                    $needs_none = 0;
                }

                if ($changed =~ m{^backend/(?:Dockerfile|requirements.*\.txt)$}m) {
                    log_message("Backend-Dependencies/Dockerfile geändert — baue nur das Backend neu …");
                    compose('up', '-d', '--build', 'backend');
                    $needs_none = 0;
                }

                if ($changed =~ /^(?:package\.json|package-lock\.json)$/m) {
                    log_message("Frontend-Dependencies geändert — starte Frontend neu (npm install läuft im Container) …");
                    compose('restart', 'frontend');
                    $needs_none = 0;
                }

                if ($needs_none) {
                    log_message("Nur Quellcode/Assets — Hot-Reload übernimmt, kein Build nötig.");
                }
            }
        }
    }

    last if $ONCE;

    my $sleep_status = run_command('sleep', $INTERVAL);
    exit $sleep_status if $sleep_status != 0;
}
