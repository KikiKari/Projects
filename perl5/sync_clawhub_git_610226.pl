#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "14d80e5c85a5ddda32e43414f1fba0a8a279f6f1e8dd3f1e82536ff50284ae59", "source_sha256": "61022646f18bff569b8abac746e220ff7bb0333624b5b9fe62e2210671ee2acc", "target_language": "perl5"}
# sync_clawhub_git.py — portiert nach perl5
# Quelle: python, OpenClaw@gateway1:scripts/sync_clawhub_git.py
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;

use Digest::SHA;
use File::Basename qw(dirname basename);
use File::Copy qw(copy);
use File::Find;
use File::Path qw(make_path remove_tree);
use Getopt::Long qw(GetOptions Configure);
use POSIX qw(strftime);

# Konfiguration
my $CLAWHUB_DIR = '/home/openclaw/.openclaw/workspace/skills';
my $GIT_DIR     = '/home/openclaw/.openclaw/workspace/git/skills';
my $BACKUP_DIR  = '/home/openclaw/.openclaw/workspace/backups/sync';
my $LOG_FILE    = '/home/openclaw/.openclaw/workspace/logs/sync-agent.log';

# Erstelle Verzeichnisse
make_path($GIT_DIR);
make_path($BACKUP_DIR);
make_path(dirname($LOG_FILE));

# Logging
sub log_message {
    my ($message, $level) = @_;
    $level //= 'INFO';

    my $timestamp = strftime('%Y-%m-%d %H:%M:%S', localtime);
    my $entry = "[$timestamp] [$level] $message";

    print "$entry\n";
    open my $fh, '>>', $LOG_FILE
        or die "Cannot open log file $LOG_FILE: $!";
    print {$fh} "$entry\n"
        or die "Cannot write to log file $LOG_FILE: $!";
    close $fh
        or die "Cannot close log file $LOG_FILE: $!";
}

# Validierung
sub validate_skill {
    my ($skill_dir) = @_;

    unless (-e "$skill_dir/SKILL.md") {
        log_message("Validation failed: " . basename($skill_dir) . " missing SKILL.md", 'ERROR');
        return 0;
    }
    return 1;
}

# Kopiert einen Verzeichnisbaum; beim Sync werden Einträge namens .git ignoriert.
sub copy_tree {
    my ($source, $destination, $ignore_git) = @_;

    find(
        {
            no_chdir => 1,
            wanted   => sub {
                my $path = $File::Find::name;
                my $relative = substr($path, length($source));
                $relative =~ s{^/}{};

                if ($ignore_git && $relative ne '' && basename($path) eq '.git') {
                    $File::Find::prune = 1 if -d $path;
                    return;
                }

                my $target_path = $relative eq ''
                    ? $destination
                    : "$destination/$relative";

                if (-d $path) {
                    make_path($target_path) unless -d $target_path;
                    return;
                }

                my $parent = dirname($target_path);
                make_path($parent) unless -d $parent;

                copy($path, $target_path)
                    or die "Failed to copy $path to $target_path: $!";

                my @stat = stat($path);
                if (@stat) {
                    chmod($stat[2] & 07777, $target_path);
                    utime($stat[8], $stat[9], $target_path);
                }
            },
        },
        $source
    );
}

# Backup
sub create_backup {
    my ($source, $skill_name) = @_;

    my $timestamp = strftime('%Y%m%d_%H%M%S', localtime);
    my $backup_path = "$BACKUP_DIR/${skill_name}_$timestamp";

    # Backup-Verzeichnis löschen, falls es existiert
    if (-e $backup_path) {
        my $errors;
        eval {
            remove_tree($backup_path, { error => \$errors });
            die "Could not remove backup directory" if $errors && @$errors;
            1;
        } or do {
            my $error = $@ || 'unknown error';
            chomp $error;
            log_message("Failed to remove existing backup $backup_path: $error", 'ERROR');
            return 0;
        };
        log_message("Removed existing backup: $backup_path");
    }

    eval {
        copy_tree($source, $backup_path, 0);
        1;
    } or do {
        my $error = $@ || 'unknown error';
        chomp $error;
        log_message("Backup failed: $error", 'ERROR');
        return 0;
    };

    log_message("Backup created: $backup_path");
    return 1;
}

# Hash-Vergleich
sub get_file_hash {
    my ($file_path) = @_;

    open my $fh, '<:raw', $file_path
        or die "Cannot open $file_path: $!";

    my $hasher = Digest::SHA->new(256);
    while (1) {
        my $bytes = read($fh, my $chunk, 4096);
        defined $bytes or die "Cannot read $file_path: $!";
        last if $bytes == 0;
        $hasher->add($chunk);
    }

    close $fh or die "Cannot close $file_path: $!";
    return $hasher->hexdigest;
}

sub find_changes {
    my ($source, $target) = @_;
    my @changes;

    find(
        {
            no_chdir => 1,
            wanted   => sub {
                my $path = $File::Find::name;
                return if $path eq $source || -d $path;

                my $relative = substr($path, length($source));
                $relative =~ s{^/}{};
                my $target_file = "$target/$relative";

                if (!-e $target_file) {
                    push @changes, "ADD ./$relative";
                } elsif (get_file_hash($path) ne get_file_hash($target_file)) {
                    push @changes, "UPDATE ./$relative";
                }
            },
        },
        $source
    );

    return @changes;
}

sub sync {
    my ($skill_name, $direction, $dry_run) = @_;

    my ($source_root, $target_root);
    if ($direction eq 'to-git') {
        ($source_root, $target_root) = ($CLAWHUB_DIR, $GIT_DIR);
    } else {
        ($source_root, $target_root) = ($GIT_DIR, $CLAWHUB_DIR);
    }

    my $source = "$source_root/$skill_name";
    my $target = "$target_root/$skill_name";

    return 0 unless validate_skill($source);

    # Backup vor Änderungen (nur wenn das Ziel existiert)
    if (!$dry_run && -e $target) {
        create_backup($target, $skill_name);
    }

    my @changes = find_changes($source, $target);

    # Dry-Run-Bericht
    if ($dry_run) {
        log_message("DRY-RUN: $skill_name - " . scalar(@changes) . " changes");
        for my $change (@changes) {
            log_message("  $change");
        }
        return 1;
    }

    # Echte Synchronisation
    log_message("SYNC: $skill_name - Applying " . scalar(@changes) . " changes");
    copy_tree($source, $target, 1);
    log_message("SYNC: $skill_name - Complete");
    return 1;
}

sub usage {
    return <<'USAGE';
Usage: sync_clawhub_git.pl --skill SKILL --direction {to-git,to-clawhub} [--dry-run] [--force]
Bidirektionaler Sync ClawHub ↔ Git
USAGE
}

sub main {
    my ($skill, $direction, $dry_run, $force, $help);
    $dry_run = 0;
    $force   = 0;
    $help    = 0;

    Configure('no_auto_abbrev', 'no_ignore_case');
    my $parsed = GetOptions(
        'skill=s'     => \$skill,
        'direction=s' => \$direction,
        'dry-run'     => \$dry_run,
        'force'       => \$force,
        'help'        => \$help,
    );

    if (!$parsed) {
        print STDERR usage();
        exit 2;
    }
    if ($help) {
        print usage();
        exit 0;
    }
    if (@ARGV || !defined($skill) || !defined($direction)
        || ($direction ne 'to-git' && $direction ne 'to-clawhub')) {
        print STDERR usage();
        exit 2;
    }

    log_message("Starting sync: $skill ($direction)");

    my $success = sync($skill, $direction, $dry_run);
    unless ($success) {
        log_message('Sync failed', 'ERROR');
        exit 1;
    }

    log_message('Sync completed');
}

main();
