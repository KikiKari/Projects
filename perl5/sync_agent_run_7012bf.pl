#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "b50c60de67503abe001bf7a9ebc3b7deeb788e35381641ebea1e1d78a26c3b12", "source_sha256": "7012bf54a442a99950a2c73407058fd2f7330b956a58bc3b2698e87ee308dec9", "target_language": "perl5"}
# sync_agent_run.py — portiert nach perl5
# Quelle: python, OpenClaw@gateway1:scripts/sync_agent_run.py
# auch in: OpenClaw@gateway2:scripts/sync_agent_run.py
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use utf8;
use open ':std', ':encoding(UTF-8)';

use lib '/home/openclaw/.openclaw/workspace/scripts';
use File::Basename qw(basename);
use File::Find qw(find);
use File::Path qw(make_path);
use File::Spec;
use JSON::PP;
use Time::HiRes qw(gettimeofday);

require sync_clawhub_git;

my $CLAWHUB_DIR = '/home/openclaw/.openclaw/workspace/skills';
my $GIT_DIR = '/home/openclaw/.openclaw/workspace/git/skills';

sub iso_timestamp {
    my ($seconds, $microseconds) = gettimeofday();
    my @t = localtime($seconds);
    return sprintf(
        '%04d-%02d-%02dT%02d:%02d:%02d.%06d',
        $t[5] + 1900, $t[4] + 1, $t[3], $t[2], $t[1], $t[0], $microseconds
    );
}

sub file_mtime {
    my ($path) = @_;
    my $max_mtime = 0;

    my $ok = eval {
        find(
            {
                no_chdir => 1,
                wanted   => sub {
                    my $file = $File::Find::name;
                    return unless -f $file;
                    return if index($file, '.git') >= 0;
                    my $mtime = (stat($file))[9];
                    $max_mtime = $mtime if defined($mtime) && $mtime > $max_mtime;
                },
            },
            $path
        );
        1;
    };

    return $ok ? $max_mtime : 0;
}

sub list_skill_dirs {
    my ($path) = @_;
    opendir(my $dh, $path) or die "Cannot open directory '$path': $!";
    my @skills = grep {
        $_ ne '.' && $_ ne '..'
            && !/^\./
            && -d File::Spec->catdir($path, $_)
    } readdir($dh);
    closedir($dh);
    return @skills;
}

sub run_quiet {
    my (@command) = @_;
    open(my $saved_stderr, '>&', \*STDERR) or die "Cannot save STDERR: $!";
    open(STDERR, '>', '/dev/null') or die "Cannot redirect STDERR: $!";
    system { $command[0] } @command;
    my $status = $?;
    open(STDERR, '>&', $saved_stderr) or die "Cannot restore STDERR: $!";
    return $status == 0;
}

sync_clawhub_git::log('=' x 70);
sync_clawhub_git::log('CLAWHUB ↔ GIT SYNC AGENT - PRODUKTIONS-LAUF');
sync_clawhub_git::log('Zeitstempel: ' . iso_timestamp());
sync_clawhub_git::log('=' x 70);

my %clawhub_skills = map { $_ => 1 } list_skill_dirs($CLAWHUB_DIR);
my %git_skills = map { $_ => 1 } list_skill_dirs($GIT_DIR);

my %results = (
    synced_to_git     => [],
    synced_to_clawhub => [],
    up_to_date        => [],
    errors            => [],
);

sync_clawhub_git::log("\n[PHASE 1] ClawHub → Git Synchronisation");
sync_clawhub_git::log('-' x 40);

my @new_in_clawhub = sort grep { !$git_skills{$_} } keys %clawhub_skills;
for my $skill (@new_in_clawhub) {
    eval {
        if (sync_clawhub_git::validate_skill(File::Spec->catdir($CLAWHUB_DIR, $skill))) {
            sync_clawhub_git::log("→ Synchronisiere $skill zu Git...");
            if (sync_clawhub_git::sync_to_git($skill, dry_run => 0)) {
                my $git_path = File::Spec->catdir($GIT_DIR, $skill);
                chdir($git_path) or die "Cannot change directory to '$git_path': $!";
                run_quiet('git', 'init', '-q');
                run_quiet('git', 'add', '.', '-f');
                my $dt = iso_timestamp();
                run_quiet('git', 'commit', '-m', "Initial: $skill", '-q');
                push @{ $results{synced_to_git} }, $skill;
                sync_clawhub_git::log("  ✓ $skill synchronisiert & Git initialisiert");
            } else {
                push @{ $results{errors} }, "$skill (sync failed)";
            }
        } else {
            push @{ $results{errors} }, "$skill (invalid)";
        }
        1;
    } or do {
        my $error = $@ || 'unknown error';
        chomp $error;
        sync_clawhub_git::log("  ✗ ERROR: $skill - $error", 'ERROR');
        push @{ $results{errors} }, "$skill (exception)";
    };
}

sync_clawhub_git::log("\n[PHASE 2] Prüfe existierende Skills auf Änderungen");
sync_clawhub_git::log('-' x 40);

my @in_both = sort grep { $git_skills{$_} } keys %clawhub_skills;
for my $skill (@in_both) {
    eval {
        my $c_mtime = file_mtime(File::Spec->catdir($CLAWHUB_DIR, $skill));
        my $g_mtime = file_mtime(File::Spec->catdir($GIT_DIR, $skill));
        my $diff = $c_mtime - $g_mtime;

        if (abs($diff) > 60) {
            if ($diff > 0) {
                sync_clawhub_git::log(sprintf("→ %s: ClawHub neuer (+%.0fs) → sync zu Git", $skill, $diff));
                if (sync_clawhub_git::sync_to_git($skill, dry_run => 0)) {
                    my $git_path = File::Spec->catdir($GIT_DIR, $skill);
                    chdir($git_path) or die "Cannot change directory to '$git_path': $!";
                    run_quiet('git', 'add', '.', '-f');
                    my $dt = iso_timestamp();
                    run_quiet('git', 'commit', '-m', "Sync from ClawHub: $dt", '-q');
                    push @{ $results{synced_to_git} }, $skill;
                } else {
                    push @{ $results{errors} }, "$skill (update failed)";
                }
            } else {
                sync_clawhub_git::log(sprintf("→ %s: Git neuer (+%.0fs) → sync zu ClawHub", $skill, abs($diff)));
                if (sync_clawhub_git::sync_to_clawhub($skill, dry_run => 0)) {
                    push @{ $results{synced_to_clawhub} }, $skill;
                } else {
                    push @{ $results{errors} }, "$skill (update failed)";
                }
            }
        } else {
            push @{ $results{up_to_date} }, $skill;
        }
        1;
    } or do {
        my $error = $@ || 'unknown error';
        chomp $error;
        sync_clawhub_git::log("  ✗ ERROR: $skill - $error", 'ERROR');
        push @{ $results{errors} }, "$skill (exception)";
    };
}

sync_clawhub_git::log("\n" . ('=' x 70));
sync_clawhub_git::log('SYNCHRONISATION ABGESCHLOSSEN');
sync_clawhub_git::log('=' x 70);
sync_clawhub_git::log('Zu Git synchronisiert:     ' . scalar @{ $results{synced_to_git} });
sync_clawhub_git::log('  ' . join(', ', @{ $results{synced_to_git} })) if @{ $results{synced_to_git} };
sync_clawhub_git::log('Zu ClawHub synchronisiert: ' . scalar @{ $results{synced_to_clawhub} });
sync_clawhub_git::log('  ' . join(', ', @{ $results{synced_to_clawhub} })) if @{ $results{synced_to_clawhub} };
sync_clawhub_git::log('Bereits aktuell:           ' . scalar @{ $results{up_to_date} });
sync_clawhub_git::log('Fehler:                    ' . scalar @{ $results{errors} });
sync_clawhub_git::log('  ' . join(', ', @{ $results{errors} })) if @{ $results{errors} };
sync_clawhub_git::log('=' x 70);

my $state_file = '/home/openclaw/.openclaw/workspace/db/sync_state.json';
my $state_dir = File::Basename::dirname($state_file);
make_path($state_dir) unless -d $state_dir;

my $state = {
    last_run => iso_timestamp(),
    results  => \%results,
};

open(my $fh, '>:encoding(UTF-8)', $state_file)
    or die "Cannot write state file '$state_file': $!";
print {$fh} JSON::PP->new->ascii(1)->pretty(1)->encode($state);
close($fh) or die "Cannot close state file '$state_file': $!";

sync_clawhub_git::log("State gespeichert: $state_file");
