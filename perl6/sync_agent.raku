#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "ca8908696fb927328557353959a6749aa7c484d44e42f10254b40c6c61435450", "source_sha256": "b32d66307e1a3da0f8c6d75edd5baa6dc5d44def64694504db90e3150bc4ac19", "target_language": "perl6"}
# sync_agent.py — portiert nach perl6
# Quelle: python, OpenClaw@gateway1:skills/clawhub-git-sync-agent/scripts/sync_agent.py
# Erzeugt: 2026-12-27 durch ABSTRACTIONS_MANAGER.py

use JSON::Fast;

constant CLAWHUB_DIR = '/home/openclaw/.openclaw/workspace/skills'.IO;
constant GIT_DIR = '/home/openclaw/.openclaw/workspace/git/skills'.IO;
constant STATE_FILE = '/home/openclaw/.openclaw/workspace/db/sync_state.json'.IO;
constant BACKUP_ROOT = '/home/openclaw/.openclaw/workspace/backups/sync_agent'.IO;
constant SYNC_SCRIPT_DIR = '/home/openclaw/.openclaw/workspace/scripts';

sub helper-call(Str $operation, %arguments = {}) {
    my $python = q:to/PYTHON/;
import json
import sys

sys.path.append('/home/openclaw/.openclaw/workspace/scripts')
import sync_clawhub_git as sync_module

request = json.loads(sys.argv[1])
operation = request["operation"]

if operation == "log":
    result = sync_module.log(request["message"], request.get("level", "INFO"))
elif operation == "sync_to_git":
    result = sync_module.sync_to_git(request["skill_name"], dry_run=request["dry_run"])
elif operation == "sync_to_clawhub":
    result = sync_module.sync_to_clawhub(request["skill_name"], dry_run=request["dry_run"])
elif operation == "validate_skill":
    result = sync_module.validate_skill(request["path"])
elif operation == "get_file_hash":
    result = sync_module.get_file_hash(request["path"])
else:
    raise ValueError("Unknown sync operation: " + operation)

print(json.dumps({"result": result}, ensure_ascii=False))
PYTHON

    my %request = operation => $operation, |%arguments;
    my $process = run 'python3', '-c', $python, to-json(%request), :out, :err;
    my $stdout = $process.out.slurp;
    my $stderr = $process.err.slurp;

    if $process.exitcode != 0 {
        die "Sync helper failed: $stderr";
    }

    my @lines = $stdout.lines.grep(*.chars);
    die "Sync helper returned no result" unless @lines;
    my %response = from-json(@lines[*-1]);
    return %response<result>;
}

sub log-message(Str $message, Str $level = 'INFO') {
    helper-call('log', { message => $message, level => $level });
}

sub timestamp(Str $format = 'backup') {
    my $now = DateTime.now;
    if $format eq 'backup' {
        return sprintf('%04d%02d%02d%02d%02d%02d',
            $now.year, $now.month, $now.day,
            $now.hour, $now.minute, $now.second);
    }
    if $format eq 'commit' {
        return sprintf('%04d-%02d-%02d %02d:%02d',
            $now.year, $now.month, $now.day,
            $now.hour, $now.minute);
    }
    return $now.Str;
}

sub load-state() {
    return { sync_history => [], pending => [] } unless STATE_FILE.f;
    from-json(STATE_FILE.slurp);
}

sub save-state(%state) {
    STATE_FILE.parent.mkdir(:parents) unless STATE_FILE.parent.d;
    STATE_FILE.spurt(to-json(%state, :pretty));
}

sub get-all-skills() {
    my %skills;

    for CLAWHUB_DIR.dir -> $directory {
        my $name = $directory.basename;
        if $directory.d
            && !$name.starts-with('.')
            && !$name.starts-with('_')
            && $directory.add('SKILL.md').f {
            %skills{$name} = True;
        }
    }

    for GIT_DIR.dir -> $directory {
        my $name = $directory.basename;
        if $directory.d
            && !$name.starts-with('.')
            && !$name.starts-with('_')
            && $directory.add('SKILL.md').f {
            %skills{$name} = True;
        }
    }

    %skills.keys.Set;
}

sub init-git-repo(IO::Path $skill-path, Str $skill-name) {
    my $git-dir = $skill-path.add('.git');
    unless $git-dir.e {
        run 'git', 'init', :cwd($skill-path), :out, :err;
        run 'git', 'add', '.', :cwd($skill-path), :out, :err;
        run 'git', 'commit', '-m', "Initial commit: $skill-name skill",
            :cwd($skill-path), :out, :err;
        log-message("Git initialized for $skill-name");
    }
}

sub backup-skill-dir(IO::Path $skill-path, Str $skill-name) {
    return unless $skill-path.e;

    my $stamp = timestamp();
    my $backup-dir = BACKUP_ROOT.add($stamp);
    $backup-dir.mkdir(:parents) unless $backup-dir.d;

    my $archive-path = $backup-dir.add("{$skill-name}_{$stamp}.tar.gz");
    my $process = run 'tar', '-czf', $archive-path.Str, '-C', $skill-path.Str, '.',
        :out, :err;
    my $stderr = $process.err.slurp;
    die "Backup failed for $skill-name: $stderr" if $process.exitcode != 0;

    log-message("Backup created for $skill-name at $archive-path");
}

sub get-hashes(IO::Path $skill-dir) {
    my %hashes;

    sub walk(IO::Path $directory) {
        for $directory.dir -> $entry {
            my $path-string = $entry.Str;
            next if $path-string.contains('.git');

            if $entry.d {
                walk($entry);
            }
            elsif $entry.f {
                my $relative = $path-string.substr($skill-dir.Str.chars + 1);
                %hashes{$relative} = helper-call('get_file_hash', { path => $path-string });
            }
        }
    }

    walk($skill-dir);
    %hashes;
}

sub sync-skill-bidirectional(Str $skill-name, Bool :$dry-run = False) {
    my $clawhub-path = CLAWHUB_DIR.add($skill-name);
    my $git-path = GIT_DIR.add($skill-name);

    if $clawhub-path.e && !$git-path.e {
        log-message("NEW in ClawHub: $skill-name → syncing to Git");
        backup-skill-dir($clawhub-path, "{$skill-name}_clawhub") unless $dry-run;

        if helper-call('sync_to_git', {
            skill_name => $skill-name,
            dry_run => $dry-run
        }) {
            init-git-repo($git-path, $skill-name) unless $dry-run;
            return 'synced_to_git';
        }
    }
    elsif $git-path.e && !$clawhub-path.e {
        log-message("NEW in Git: $skill-name → syncing to ClawHub");
        backup-skill-dir($git-path, "{$skill-name}_git") unless $dry-run;

        if helper-call('sync_to_clawhub', {
            skill_name => $skill-name,
            dry_run => $dry-run
        }) {
            return 'synced_to_clawhub';
        }
    }
    elsif $clawhub-path.e && $git-path.e {
        unless helper-call('validate_skill', { path => $clawhub-path.Str }) {
            log-message("Validation failed for ClawHub skill: $skill-name", 'ERROR');
            return 'error';
        }
        unless helper-call('validate_skill', { path => $git-path.Str }) {
            log-message("Validation failed for Git skill: $skill-name", 'ERROR');
            return 'error';
        }

        my %clawhub-hashes = get-hashes($clawhub-path);
        my %git-hashes = get-hashes($git-path);

        if %clawhub-hashes ne %git-hashes {
            log-message("Content difference detected for: $skill-name");

            my $direction = $clawhub-path.modified >= $git-path.modified
                ?? 'to-git'
                !! 'to-clawhub';
            log-message("UPDATE: $skill-name → syncing $direction");

            unless $dry-run {
                backup-skill-dir($clawhub-path, "{$skill-name}_clawhub");
                backup-skill-dir($git-path, "{$skill-name}_git");
            }

            my $synced = $direction eq 'to-git'
                ?? helper-call('sync_to_git', {
                    skill_name => $skill-name,
                    dry_run => $dry-run
                })
                !! helper-call('sync_to_clawhub', {
                    skill_name => $skill-name,
                    dry_run => $dry-run
                });

            if $synced {
                if !$dry-run && $direction eq 'to-git' {
                    run 'git', 'add', '.', :cwd($git-path), :out, :err;
                    run 'git', 'commit', '-m',
                        "Sync from ClawHub content diff: {timestamp('commit')}",
                        :cwd($git-path), :out, :err;
                }
                return $direction eq 'to-git' ?? 'updated_git' !! 'updated_clawhub';
            }

            log-message("Failed to sync $skill-name to Git after content diff", 'ERROR');
            return 'error';
        }

        log-message("Content is identical for: $skill-name");
        return 'no_change';
    }

    'no_change';
}

sub main() {
    my $dry-run = False;

    for @*ARGS -> $argument {
        given $argument {
            when '--dry-run' { $dry-run = True }
            when '--help' | '-h' {
                say 'usage: sync_agent.raku [--dry-run]';
                exit 0;
            }
            default {
                die "Unknown argument: $argument\n";
            }
        }
    }

    log-message('=== ClawHub ↔ Git Sync Agent gestartet ===');

    my %state = load-state();
    my $all-skills = get-all-skills();
    log-message("Gefundene Skills: {$all-skills.elems}");

    my %results =
        synced_to_git => [],
        synced_to_clawhub => [],
        updated_git => [],
        updated_clawhub => [],
        no_change => [],
        errors => [];

    for $all-skills.keys.sort -> $skill {
        try {
            my $result = sync-skill-bidirectional($skill, :dry-run($dry-run));
            %results{$result}.push($skill);
            CATCH {
                default {
                    log-message("ERROR syncing $skill: $_", 'ERROR');
                    %results<errors>.push($skill);
                }
            }
        }
    }

    log-message("\n=== SYNC ZUSAMMENFASSUNG ===");
    log-message("Neu in Git: {%results<synced_to_git>.elems} - {to-json(%results<synced_to_git>)}");
    log-message("Neu in ClawHub: {%results<synced_to_clawhub>.elems} - {to-json(%results<synced_to_clawhub>)}");
    log-message("Git aktualisiert: {%results<updated_git>.elems} - {to-json(%results<updated_git>)}");
    log-message("ClawHub aktualisiert: {%results<updated_clawhub>.elems} - {to-json(%results<updated_clawhub>)}");
    log-message("Keine Änderung: {%results<no_change>.elems}");
    log-message("Fehler: {%results<errors>.elems} - {to-json(%results<errors>)}");

    unless $dry-run {
        %state<sync_history> //= [];
        %state<sync_history>.push({
            timestamp => timestamp('iso'),
            results => %results
        });
        %state<sync_history> = %state<sync_history>.tail(100);
        save-state(%state);
    }

    log-message("=== Sync Agent beendet ===\n");
}

main();
