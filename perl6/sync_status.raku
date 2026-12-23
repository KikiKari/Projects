#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "1138934c0c492d05bfdae7e386e10fc56379ecaa2584f59e5410cd1ca69375fd", "source_sha256": "bdae82d3ec0fc4e8614fc802f7059942e7aba36bab0cd06bdf01f8376c3c863c", "target_language": "perl6"}
# sync_status.py — portiert nach perl6
# Quelle: python, OpenClaw@gateway1:skills/sync-utils/scripts/sync_status.py
# auch in: OpenClaw@gateway2:skills/sync-utils/scripts/sync_status.py
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

use JSON::Fast;

my constant CLAWHUB-DIR = IO::Path.new("/home/openclaw/.openclaw/workspace/skills");
my constant GIT-DIR = IO::Path.new("/home/openclaw/.openclaw/workspace/git/skills");
my constant STATE-FILE = IO::Path.new("/home/openclaw/.openclaw/workspace/db/sync_state.json");

sub format-date-time($date-time) {
    sprintf(
        '%04d-%02d-%02d %02d:%02d:%02d',
        $date-time.year,
        $date-time.month,
        $date-time.day,
        $date-time.hour,
        $date-time.minute,
        $date-time.second.Int
    )
}

sub files-under(IO::Path $root) {
    my @files;

    for $root.dir -> $entry {
        if $entry.f {
            @files.push($entry);
        }
        elsif $entry.d {
            @files.append(files-under($entry));
        }
    }

    @files
}

sub check-skill-status(Str $skill-name) {
    my $clawhub-path = CLAWHUB-DIR.add($skill-name);
    my $git-path = GIT-DIR.add($skill-name);

    my %status = (
        name          => $skill-name,
        in_clawhub    => $clawhub-path.e,
        in_git        => $git-path.e,
        has_git_repo  => ($git-path.e ?? $git-path.add('.git').e !! False),
        status        => 'unknown',
        last_modified => {}
    );

    if %status<in_clawhub> && !%status<in_git> {
        %status<status> = 'only_clawhub';
    }
    elsif %status<in_git> && !%status<in_clawhub> {
        %status<status> = 'only_git';
    }
    elsif %status<in_clawhub> && %status<in_git> {
        try {
            my @clawhub-times = files-under($clawhub-path).map({ .modified.to-posix });
            my @git-times = files-under($git-path)
                .grep({ !.Str.contains('.git') })
                .map({ .modified.to-posix });

            die "No files found" unless @clawhub-times && @git-times;

            my $clawhub-mtime = @clawhub-times.max;
            my $git-mtime = @git-times.max;

            %status<last_modified><clawhub> =
                format-date-time(DateTime.from-posix($clawhub-mtime));
            %status<last_modified><git> =
                format-date-time(DateTime.from-posix($git-mtime));

            if ($clawhub-mtime - $git-mtime).abs < 60 {
                %status<status> = 'synced';
            }
            elsif $clawhub-mtime > $git-mtime {
                %status<status> = 'clawhub_newer';
            }
            else {
                %status<status> = 'git_newer';
            }

            CATCH {
                default {
                    %status<status> = 'error';
                }
            }
        }
    }

    %status
}

sub main() {
    say '=' x 80;
    say 'ClawHub ↔ Git Sync Status';
    say '=' x 80;
    say 'Zeitpunkt: ' ~ format-date-time(DateTime.now);
    say '';

    my %all-skills;

    if CLAWHUB-DIR.e {
        for CLAWHUB-DIR.dir -> $directory {
            %all-skills{$directory.basename} = True
                if $directory.d && !$directory.basename.starts-with('.');
        }
    }

    if GIT-DIR.e {
        for GIT-DIR.dir -> $directory {
            %all-skills{$directory.basename} = True
                if $directory.d && !$directory.basename.starts-with('.');
        }
    }

    my %categories = (
        synced       => [],
        clawhub_newer => [],
        git_newer    => [],
        only_clawhub => [],
        only_git    => [],
        error       => []
    );

    for %all-skills.keys.sort -> $skill {
        my %status = check-skill-status($skill);
        %categories{%status<status>}.push(%status);
    }

    say "📊 Gesamt: {%all-skills.elems} Skills";
    say '';

    if %categories<synced> {
        say "✅ Synchronisiert ({%categories<synced>.elems})";
        for %categories<synced> -> %s {
            say "   - {%s<name>}";
        }
        say '';
    }

    if %categories<clawhub_newer> {
        say "🔄 ClawHub neuer ({%categories<clawhub_newer>.elems})";
        for %categories<clawhub_newer> -> %s {
            say "   - {%s<name>} (ClawHub: {%s<last_modified><clawhub>})";
        }
        say '';
    }

    if %categories<git_newer> {
        say "🔄 Git neuer ({%categories<git_newer>.elems})";
        for %categories<git_newer> -> %s {
            say "   - {%s<name>} (Git: {%s<last_modified><git>})";
        }
        say '';
    }

    if %categories<only_clawhub> {
        say "📦 Nur in ClawHub ({%categories<only_clawhub>.elems})";
        for %categories<only_clawhub> -> %s {
            say "   - {%s<name>}";
        }
        say '';
    }

    if %categories<only_git> {
        say "📁 Nur in Git ({%categories<only_git>.elems})";
        for %categories<only_git> -> %s {
            say "   - {%s<name>}";
        }
        say '';
    }

    if %categories<error> {
        say "❌ Fehler ({%categories<error>.elems})";
        for %categories<error> -> %s {
            say "   - {%s<name>}";
        }
        say '';
    }

    if STATE-FILE.e {
        my $state = from-json(STATE-FILE.slurp);
        my $last-sync = $state<last_sync> // {};
        my @last-runs = $last-sync.keys;

        if @last-runs {
            say "📅 Letzter automatischer Sync: {@last-runs[*-1]}";
        }
    }

    say '=' x 80;
}

main();
