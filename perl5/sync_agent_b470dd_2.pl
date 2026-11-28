#!/usr/bin/perl
# abstraction-provenance: {"artifact_sha256": "f0e047d2ab972773cb5a0791d1d9331baa58d5ae5a0f9acbb6216fc5fa264da8", "source_sha256": "b470dd345a01d0a6c2fec8e2dd8ccd0a3b59e67f44ce1aa0e6f4d9c34420b355", "target_language": "perl5"}
# sync_agent.py — portiert nach perl5
# Quelle: python, OpenClaw@gateway2:skills/clawhub-git-sync-agent/scripts/sync_agent.py
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use JSON;
use File::Path qw(make_path);
use File::Spec;
use Cwd;

# Permanenter ClawHub ↔ Git Sync Agent
# Multi-Node fähig, stündliche Ausführung

# Konfiguration
my $CLAWHUB_DIR = "/home/openclaw/.openclaw/workspace/skills";
my $GIT_DIR = "/home/openclaw/.openclaw/workspace/git/skills";
my $STATE_FILE = "/home/openclaw/.openclaw/workspace/db/sync_state.json";

# Reservierte Skill-Namen (müssen aus sync_clawhub_git.pm importiert werden)
my @RESERVED_SKILL_NAMES = qw(.git .svn);

# Lade externe Funktionen
require '/home/openclaw/.openclaw/workspace/scripts/sync_clawhub_git.pm';
sync_clawhub_git->import();

sub load_state {
    # Lädt den Sync-State
    if (-f $STATE_FILE) {
        open my $fh, '<', $STATE_FILE or die "Cannot open $STATE_FILE: $!";
        local $/;
        my $content = <$fh>;
        close $fh;
        return decode_json($content);
    }
    return { sync_history => [], pending => [] };
}

sub save_state {
    # Speichert den Sync-State
    my ($state) = @_;
    my ($volume, $directories) = File::Spec->splitpath($STATE_FILE);
    my $parent_dir = File::Spec->catpath($volume, $directories, '');
    
    unless (-d $parent_dir) {
        make_path($parent_dir) or die "Cannot create directory $parent_dir: $!";
    }
    
    open my $fh, '>', $STATE_FILE or die "Cannot open $STATE_FILE: $!";
    print $fh encode_json($state);
    close $fh;
}

sub get_all_skills {
    # Findet alle Skills in beiden Verzeichnissen
    my %skills;
    
    # Durchsuche ClawHub-Verzeichnis
    opendir(my $dh, $CLAWHUB_DIR) or die "Cannot open directory $CLAWHUB_DIR: $!";
    while (readdir $dh) {
        next if /^\./;  # Versteckte Dateien überspringen
        my $path = "$CLAWHUB_DIR/$_";
        next unless -d $path;
        next if grep { $_ eq $_ } @RESERVED_SKILL_NAMES;
        next unless -f "$path/SKILL.md";
        $skills{$_} = 1;
    }
    closedir $dh;
    
    # Durchsuche Git-Verzeichnis
    opendir($dh, $GIT_DIR) or die "Cannot open directory $GIT_DIR: $!";
    while (readdir $dh) {
        next if /^\./;  # Versteckte Dateien überspringen
        my $path = "$GIT_DIR/$_";
        next unless -d $path;
        next if grep { $_ eq $_ } @RESERVED_SKILL_NAMES;
        next unless -f "$path/SKILL.md";
        $skills{$_} = 1;
    }
    closedir $dh;
    
    return keys %skills;
}

sub init_git_repo {
    # Initialisiert Git-Repo wenn nötig
    my ($skill_path, $skill_name) = @_;
    my $git_dir = "$skill_path/.git";
    
    unless (-d $git_dir) {
        chdir $skill_path or die "Cannot change to directory $skill_path: $!";
        system("git", "init") == 0 or die "git init failed: $?";
        system("git", "add", ".") == 0 or die "git add failed: $?";
        system("git", "commit", "-m", "Initial commit: $skill_name skill") == 0 or die "git commit failed: $?";
        log_msg("Git initialized for $skill_name");
    }
}

sub sync_skill_bidirectional {
    # Bidirektionale Synchronisation eines Skills
    my ($skill_name) = @_;
    my $clawhub_path = "$CLAWHUB_DIR/$skill_name";
    my $git_path = "$GIT_DIR/$skill_name";
    
    # Fall 1: Nur in ClawHub → zu Git
    if (-d $clawhub_path && !-d $git_path) {
        log_msg("NEW in ClawHub: $skill_name → syncing to Git");
        if (sync_to_git($skill_name, 0)) {  # dry_run = false
            init_git_repo($git_path, $skill_name);
            return "synced_to_git";
        }
    }
    
    # Fall 2: Nur in Git → zu ClawHub
    elsif (-d $git_path && !-d $clawhub_path) {
        log_msg("NEW in Git: $skill_name → syncing to ClawHub");
        if (sync_to_clawhub($skill_name, 0)) {  # dry_run = false
            return "synced_to_clawhub";
        }
    }
    
    # Fall 3: In beiden vorhanden
    elsif (-d $clawhub_path && -d $git_path) {
        unless (validate_skill($clawhub_path)) {
            log_msg("Validation failed for ClawHub skill: $skill_name", "ERROR");
            return "error";
        }
        unless (validate_skill($git_path)) {
            log_msg("Validation failed for Git skill: $skill_name", "ERROR");
            return "error";
        }

        my $clawhub_changes = preview_changes($clawhub_path, $git_path);
        my $git_changes = preview_changes($git_path, $clawhub_path);

        if (!$clawhub_changes && !$git_changes) {
            log_msg("Content is identical for: $skill_name");
            return "no_change";
        }

        if ($clawhub_changes && !$git_changes) {
            log_msg("Content difference detected for: $skill_name");
            log_msg("UPDATE: $skill_name ClawHub content is newer or different → syncing to Git");
            if (sync_to_git($skill_name, 0)) {  # dry_run = false
                chdir $git_path or die "Cannot change to directory $git_path: $!";
                system("git", "add", ".") == 0 or die "git add failed: $?";
                my $timestamp = localtime();
                system("git", "commit", "-m", "Sync from ClawHub content diff: $timestamp") == 0 or die "git commit failed: $?";
                return "updated_git";
            }
            log_msg("Failed to sync $skill_name to Git after content diff", "ERROR");
            return "error";
        }

        if ($git_changes && !$clawhub_changes) {
            log_msg("Content difference detected for: $skill_name");
            log_msg("UPDATE: $skill_name Git content is newer or different → syncing to ClawHub");
            if (sync_to_clawhub($skill_name, 0)) {  # dry_run = false
                return "updated_clawhub";
            }
            log_msg("Failed to sync $skill_name to ClawHub after content diff", "ERROR");
            return "error";
        }

        log_msg("Content difference detected for: $skill_name");
        if (newest_mtime($clawhub_path) >= newest_mtime($git_path)) {
            log_msg("UPDATE: $skill_name ClawHub content is newer or different → syncing to Git");
            if (sync_to_git($skill_name, 0)) {  # dry_run = false
                chdir $git_path or die "Cannot change to directory $git_path: $!";
                system("git", "add", ".") == 0 or die "git add failed: $?";
                my $timestamp = localtime();
                system("git", "commit", "-m", "Sync from ClawHub content diff: $timestamp") == 0 or die "git commit failed: $?";
                return "updated_git";
            }
        } else {
            log_msg("UPDATE: $skill_name Git content is newer or different → syncing to ClawHub");
            if (sync_to_clawhub($skill_name, 0)) {  # dry_run = false
                return "updated_clawhub";
            }
        }

        log_msg("Failed to resolve content diff for $skill_name", "ERROR");
        return "error";
    }
    
    return "no_change";
}

sub get_hashes {
    # Erzeugt ein Dictionary von Datei-Hashes für einen Skill-Ordner
    my ($skill_dir) = @_;
    my %hashes;
    
    my @files = iter_sync_files($skill_dir);
    for my $file_info (@files) {
        my ($file_path, $rel_path) = @$file_info;
        $hashes{$rel_path} = get_file_hash($file_path);
    }
    
    return %hashes;
}

sub preview_changes {
    # Berechnet Sync-Änderungen in einer Richtung, ohne zu schreiben
    my ($source_dir, $target_dir) = @_;
    my @changes;
    
    my @files = iter_sync_files($source_dir);
    for my $file_info (@files) {
        my ($src_file, $rel_path) = @$file_info;
        my $tgt_file = "$target_dir/$rel_path";
        
        if (!-f $tgt_file) {
            push @changes, "ADD $rel_path";
        } elsif (get_file_hash($src_file) ne get_file_hash($tgt_file)) {
            push @changes, "UPDATE $rel_path";
        }
    }
    
    return \@changes;
}

sub newest_mtime {
    # Ermittelt die neueste mtime über alle relevanten Dateien
    my ($skill_dir) = @_;
    my @mtimes;
    
    my @files = iter_sync_files($skill_dir);
    for my $file_info (@files) {
        my ($file_path) = @$file_info;
        push @mtimes, (stat $file_path)[9];  # mtime
    }
    
    return @mtimes ? (sort { $b <=> $a } @mtimes)[0] : 0.0;
}

sub main {
    # Hauptfunktion des Sync-Agents mit Dry-Run Phase
    log_msg("=== ClawHub ↔ Git Sync Agent gestartet ===");
    
    # Load previous state
    my $state = load_state();
    my @all_skills = get_all_skills();
    log_msg("Gefundene Skills: " . scalar(@all_skills));
    
    # Dry-Run Phase: only report changes, no actual modifications
    log_msg("--- Dry-Run Phase Start ---");
    for my $skill (sort @all_skills) {
        # Perform dry-run sync in both directions to capture potential changes
        sync_to_git($skill, 1);      # dry_run = true
        sync_to_clawhub($skill, 1);  # dry_run = true
    }
    log_msg("--- Dry-Run Phase End ---");
    
    my %results = (
        synced_to_git     => [],
        synced_to_clawhub => [],
        updated_git       => [],
        updated_clawhub   => [],
        no_change         => [],
        errors            => []
    );
    
    # Actual Sync Phase
    for my $skill (sort @all_skills) {
        eval {
            my $result = sync_skill_bidirectional($skill);
            push @{$results{$result}}, $skill;
        };
        if ($@) {
            log_msg("ERROR syncing $skill: $@", "ERROR");
            push @{$results{errors}}, $skill;
        }
    }
    
    # Zusammenfassung
    log_msg("\n=== SYNC ZUSAMMENFASSUNG ===");
    log_msg("Neu in Git: " . scalar(@{$results{synced_to_git}}) . " - " . join(", ", @{$results{synced_to_git}}));
    log_msg("Neu in ClawHub: " . scalar(@{$results{synced_to_clawhub}}) . " - " . join(", ", @{$results{synced_to_clawhub}}));
    log_msg("Git aktualisiert: " . scalar(@{$results{updated_git}}) . " - " . join(", ", @{$results{updated_git}}));
    log_msg("ClawHub aktualisiert: " . scalar(@{$results{updated_clawhub}}) . " - " . join(", ", @{$results{updated_clawhub}}));
    log_msg("Keine Änderung: " . scalar(@{$results{no_change}}));
    log_msg("Fehler: " . scalar(@{$results{errors}}) . " - " . join(", ", @{$results{errors}}));
    
    # State speichern
    unless (exists $state->{sync_history}) {
        $state->{sync_history} = [];
    }
    
    push @{$state->{sync_history}}, {
        timestamp => localtime(),
        results   => \%results
    };
    
    # Nur letzte 100 Einträge behalten
    splice(@{$state->{sync_history}}, 0, $#{$state->{sync_history}} - 99) if $#{$state->{sync_history}} > 99;
    
    save_state($state);
    log_msg("=== Sync Agent beendet ===\n");
}

main() if __FILE__ eq $0;
