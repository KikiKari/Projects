#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "9159b76a1509548091cbffd3c77cad70b770742205acd33ce4550de3fc6da499", "source_sha256": "2a279f44187e822afbb6a0af5593a2890c8e99b41f885f5d063355b6ea20b921", "target_language": "perl5"}
# sync_clawhub_git.py — portiert nach perl5
# Quelle: python, OpenClaw@gateway2:scripts/sync_clawhub_git.py
# auch in: Projects@clawhub:clawhub/Skills/sync_clawhub_git.py
# Erzeugt: 2026-12-27 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;

use Cwd qw(abs_path);
use Digest::SHA;
use File::Basename qw(dirname basename);
use File::Copy qw(copy);
use File::Path qw(make_path remove_tree);
use File::Spec;
use Getopt::Long qw(GetOptions);

# Konfiguration
# Pfade relativ zu diesem Repository auflösen, damit der Helfer sowohl im
# gehosteten Workspace als auch in Umgebungen ohne /workspace-Mount funktioniert.
my $script_path = abs_path(__FILE__) // File::Spec->rel2abs(__FILE__);
my $WORKSPACE_ROOT = dirname(dirname($script_path));
my $CLAWHUB_DIR = File::Spec->catdir($WORKSPACE_ROOT, 'skills');
my $GIT_DIR = File::Spec->catdir($WORKSPACE_ROOT, 'git', 'skills');
my $BACKUP_DIR = File::Spec->catdir($WORKSPACE_ROOT, 'backups', 'sync');
my $LOG_FILE = File::Spec->catfile($WORKSPACE_ROOT, 'logs', 'sync-agent.log');

my %IGNORED_NAMES = map { $_ => 1 } qw(
    .git .clawhub node_modules __pycache__ .pytest_cache
);
my %RESERVED_SKILL_NAMES = map { $_ => 1 } qw(
    github-clones skills backups .restore git Abstraktionen
);
my %PRESERVED_TARGET_NAMES = %IGNORED_NAMES;

# Verzeichnisse erstellen
make_path($GIT_DIR);
make_path($BACKUP_DIR);
make_path(dirname($LOG_FILE));

# Logging
sub log_message {
    my ($message, $level) = @_;
    $level //= 'INFO';

    my $timestamp = strftime_local();
    my $entry = "[$timestamp] [$level] $message";
    print "$entry\n";

    open my $fh, '>>', $LOG_FILE or die "Cannot open $LOG_FILE: $!";
    print {$fh} "$entry\n" or die "Cannot write to $LOG_FILE: $!";
    close $fh or die "Cannot close $LOG_FILE: $!";
}

sub strftime_local {
    my @time = localtime();
    return sprintf(
        '%04d-%02d-%02d %02d:%02d:%02d',
        $time[5] + 1900, $time[4] + 1, $time[3],
        $time[2], $time[1], $time[0]
    );
}

sub path_name {
    my ($path) = @_;
    return basename($path);
}

sub path_join {
    return File::Spec->catfile(@_);
}

sub is_ignored_path {
    my ($path) = @_;
    my @parts = File::Spec->splitdir($path);
    for my $part (@parts) {
        return 1 if exists $IGNORED_NAMES{$part};
    }
    return 1 if $path =~ /\.pyc\z/;
    return 0;
}

sub is_generated_duplicate_path {
    my ($root, $rel_path) = @_;
    my @parts = grep { length $_ && $_ ne File::Spec->curdir() }
                File::Spec->splitdir($rel_path);
    return 0 unless @parts;

    return 1 if $parts[0] eq path_name($root);
    for my $i (1 .. $#parts) {
        return 1 if $parts[$i] eq $parts[$i - 1];
    }
    return 0;
}

sub iter_sync_files {
    my ($root) = @_;
    my @result;

    my $visit;
    $visit = sub {
        my ($current_root, $rel_root) = @_;

        my @rel_parts = grep { length $_ && $_ ne File::Spec->curdir() }
                        File::Spec->splitdir($rel_root);
        my $normalized_rel_root = File::Spec->catfile(@rel_parts);
        $normalized_rel_root = '' unless @rel_parts;

        return if is_ignored_path($normalized_rel_root);

        opendir my $dh, $current_root or return;
        my @entries = grep { $_ ne '.' && $_ ne '..' } readdir $dh;
        closedir $dh;

        my (@dirs, @files);
        for my $entry (@entries) {
            my $full_path = path_join($current_root, $entry);
            if (-d $full_path) {
                push @dirs, $entry;
            } else {
                push @files, $entry;
            }
        }

        for my $directory (@dirs) {
            next if exists $IGNORED_NAMES{$directory};
            next if $directory =~ /\A__pycache__/;
            my $rel_dir = length($normalized_rel_root)
                ? path_join($normalized_rel_root, $directory)
                : $directory;
            next if is_generated_duplicate_path($root, $rel_dir);
        }

        for my $file (@files) {
            next if exists $IGNORED_NAMES{$file};
            next if $file =~ /\.pyc\z/;

            my $file_path = path_join($current_root, $file);
            my $rel_path = length($normalized_rel_root)
                ? path_join($normalized_rel_root, $file)
                : $file;

            next if is_ignored_path($rel_path);
            next if is_generated_duplicate_path($root, $rel_path);
            next if $file eq 'SKILL.md' && $rel_path ne 'SKILL.md';
            next unless -f $file_path;

            push @result, [$file_path, $rel_path];
        }

        for my $directory (@dirs) {
            next if exists $IGNORED_NAMES{$directory};
            next if $directory =~ /\A__pycache__/;

            my $dir_path = path_join($current_root, $directory);
            next if -l $dir_path;

            my $rel_dir = length($normalized_rel_root)
                ? path_join($normalized_rel_root, $directory)
                : $directory;
            next if is_generated_duplicate_path($root, $rel_dir);

            $visit->($dir_path, $rel_dir);
        }
    };

    $visit->($root, '');
    return @result;
}

# Validierung
sub validate_skill {
    my ($skill_dir) = @_;
    my $name = path_name($skill_dir);

    if (exists $RESERVED_SKILL_NAMES{$name}) {
        log_message(
            "Validation failed: $name is reserved and must not be synced as a skill",
            'ERROR'
        );
        return 0;
    }

    unless (-e path_join($skill_dir, 'SKILL.md')) {
        log_message("Validation failed: $name missing SKILL.md", 'ERROR');
        return 0;
    }
    return 1;
}

sub reset_sync_target {
    my ($target) = @_;
    make_path($target) unless -d $target;

    opendir my $dh, $target or die "Cannot open directory $target: $!";
    my @children = grep { $_ ne '.' && $_ ne '..' } readdir $dh;
    closedir $dh;

    for my $child (@children) {
        next if exists $PRESERVED_TARGET_NAMES{$child};

        my $child_path = path_join($target, $child);
        if (-d $child_path && !-l $child_path) {
            my $errors;
            remove_tree($child_path, { error => \$errors });
            die "Cannot remove $child_path" if @$errors;
        } else {
            unlink $child_path or die "Cannot unlink $child_path: $!";
        }
    }
}

sub copy_file_with_metadata {
    my ($source, $destination) = @_;
    copy($source, $destination)
        or die "Cannot copy $source to $destination: $!";

    my @stat = stat($source);
    if (@stat) {
        chmod($stat[2] & 07777, $destination)
            or die "Cannot chmod $destination: $!";
        utime($stat[8], $stat[9], $destination)
            or die "Cannot set timestamps on $destination: $!";
    }
}

sub copy_sync_files {
    my ($source, $target) = @_;
    reset_sync_target($target);

    for my $item (iter_sync_files($source)) {
        my ($src_file, $rel_path) = @$item;
        my $dest_file = path_join($target, $rel_path);
        my $parent = dirname($dest_file);
        make_path($parent) unless -d $parent;
        copy_file_with_metadata($src_file, $dest_file);
    }
}

# Backup
sub copy_tree_for_backup {
    my ($source, $destination) = @_;

    make_path($destination);

    opendir my $dh, $source or die "Cannot open directory $source: $!";
    my @entries = grep { $_ ne '.' && $_ ne '..' } readdir $dh;
    closedir $dh;

    for my $entry (@entries) {
        next if exists $IGNORED_NAMES{$entry};
        next if $entry =~ /\.pyc\z/;

        my $src_path = path_join($source, $entry);
        my $dest_path = path_join($destination, $entry);

        if (-d $src_path && !-l $src_path) {
            copy_tree_for_backup($src_path, $dest_path);
        } else {
            copy_file_with_metadata($src_path, $dest_path);
        }
    }
}

sub create_backup {
    my ($source, $skill_name) = @_;
    my @time = localtime();
    my $timestamp = sprintf(
        '%04d%02d%02d_%02d%02d%02d',
        $time[5] + 1900, $time[4] + 1, $time[3],
        $time[2], $time[1], $time[0]
    );
    my $backup_path = path_join($BACKUP_DIR, "${skill_name}_${timestamp}");

    if (-e $backup_path) {
        my $ok = eval {
            my $errors;
            remove_tree($backup_path, { error => \$errors });
            die "Cannot remove $backup_path" if @$errors;
            1;
        };
        if (!$ok) {
            my $error = $@ || 'unknown error';
            chomp $error;
            log_message("Failed to remove existing backup $backup_path: $error", 'ERROR');
            return 0;
        }
        log_message("Removed existing backup: $backup_path");
    }

    my $ok = eval {
        copy_tree_for_backup($source, $backup_path);
        1;
    };
    if (!$ok) {
        my $error = $@ || 'unknown error';
        chomp $error;
        log_message("Backup failed: $error", 'ERROR');
        return 0;
    }

    log_message("Backup created: $backup_path");
    return 1;
}

# Hash-Vergleich
sub get_file_hash {
    my ($file_path) = @_;
    return '' unless -f $file_path;

    my $hasher = Digest::SHA->new(256);
    my $ok = eval {
        open my $fh, '<:raw', $file_path
            or die "Cannot open $file_path: $!";
        while (1) {
            my $read = read($fh, my $chunk, 4096);
            die "Cannot read $file_path: $!" unless defined $read;
            last if $read == 0;
            $hasher->add($chunk);
        }
        close $fh or die "Cannot close $file_path: $!";
        1;
    };

    if (!$ok) {
        my $error = $@ || 'unknown error';
        chomp $error;
        log_message("Failed to hash $file_path: $error", 'ERROR');
        return '';
    }

    return $hasher->hexdigest;
}

sub sync_skill {
    my ($skill_name, $direction, $dry_run) = @_;

    my ($source_dir, $target_dir);
    if ($direction eq 'to-git') {
        $source_dir = path_join($CLAWHUB_DIR, $skill_name);
        $target_dir = path_join($GIT_DIR, $skill_name);
    } else {
        $source_dir = path_join($GIT_DIR, $skill_name);
        $target_dir = path_join($CLAWHUB_DIR, $skill_name);
    }

    return 0 unless validate_skill($source_dir);

    # Backup vor Änderungen (nur wenn target existiert)
    if (!$dry_run && -e $target_dir) {
        create_backup($target_dir, $skill_name);
    }

    # Änderungen erkennen
    my @changes;
    for my $item (iter_sync_files($source_dir)) {
        my ($src_file, $rel_path) = @$item;
        my $tgt_file = path_join($target_dir, $rel_path);

        if (!-e $tgt_file) {
            push @changes, "ADD $rel_path";
        } elsif (get_file_hash($src_file) ne get_file_hash($tgt_file)) {
            push @changes, "UPDATE $rel_path";
        }
    }

    # Dry-Run Report
    if ($dry_run) {
        log_message("DRY-RUN: $skill_name - " . scalar(@changes) . " changes");
        log_message("  $_") for @changes;
        return 1;
    }

    # Echte Synchronisation
    log_message("SYNC: $skill_name - Applying " . scalar(@changes) . " changes");
    copy_sync_files($source_dir, $target_dir);
    log_message("SYNC: $skill_name - Complete");
    return 1;
}

# Hauptfunktion
sub main {
    my ($skill, $direction, $dry_run, $force, $help);

    my $parsed = GetOptions(
        'skill=s'      => \$skill,
        'direction=s'  => \$direction,
        'dry-run'      => \$dry_run,
        'force'        => \$force,
        'help|h'       => \$help,
    );

    if ($help) {
        print "Usage: $0 --skill SKILL --direction {to-git,to-clawhub} [--dry-run] [--force]\n";
        exit 0;
    }

    unless ($parsed && !@ARGV && defined $skill && defined $direction
            && ($direction eq 'to-git' || $direction eq 'to-clawhub')) {
        print STDERR "Usage: $0 --skill SKILL --direction {to-git,to-clawhub} [--dry-run] [--force]\n";
        exit 2;
    }

    $dry_run //= 0;
    $force //= 0;

    log_message("Starting sync: $skill ($direction)");

    my $success = sync_skill($skill, $direction, $dry_run);

    unless ($success) {
        log_message('Sync failed', 'ERROR');
        exit 1;
    }

    log_message('Sync completed');
}

main();
