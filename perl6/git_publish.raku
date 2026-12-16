#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "21ebee417797e0f176812722e469bb8c640278313d36ab55000af308fba3a0db", "source_sha256": "4c10c6b6fd911cb95da119f761f402073d1a836cab6b40a9f3b989536d5df5ec", "target_language": "perl6"}
# git_publish.py — portiert nach perl6
# Quelle: python, OpenClaw@gateway1:skills/git-publish-agent/scripts/git_publish.py
# auch in: OpenClaw@gateway2:skills/git-publish-agent/scripts/git_publish.py
# Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

# Git Publish Agent - Automatisierte Skill-Veröffentlichung

my IO::Path $SKILLS-DIR = $*HOME.add('.openclaw/workspace/skills');

sub git-commit(IO::Path $skill-path, Str $message = '' --> Bool) {
    # Commit skill changes.
    unless $message {
        $message = "[skill] Auto-update {$skill-path.basename} - {DateTime.now}";
    }

    run 'git', 'add', $skill-path, :cwd($SKILLS-DIR.parent);
    my $proc = run 'git', 'commit', '-m', $message,
        :cwd($SKILLS-DIR.parent), :out, :err;
    $proc.out.slurp(:close);
    $proc.err.slurp(:close);
    $proc.success;
}

sub clawhub-publish(Str $skill-name) {
    # Publish to ClawHub.
    my $skill-path = $SKILLS-DIR / $skill-name;
    my $proc = run 'clawhub', 'publish', $skill-path,
        '--slug',  $skill-name,
        '--version', '1.0.0',
        :out, :err;
    my $output = $proc.out.slurp(:close);
    $proc.err.slurp(:close);
    $proc.success, $output;
}

sub batch-publish() {
    # Publish all changed skills with rate limiting.
    # Check git status
    my $proc = run 'git', 'status', '--short', $SKILLS-DIR, :out, :err;
    my $stdout = $proc.out.slurp(:close);
    $proc.err.slurp(:close);

    my @changed;
    for $stdout.lines -> $line {
        if $line.trim and $line.contains('skills/') {
            my $skill = $line.split('skills/').tail.split('/')[0];
            unless $skill ∈ @changed {
                @changed.push($skill);
            }
        }
    }

    say 'Changed skills: [' ~ @changed.map({ "'" ~ $_ ~ "'" }).join(', ') ~ ']';

    # Publish with delay
    my @batch = @changed.head(5);  # Max 5 per batch
    for @batch.kv -> $i, $skill {
        if $i > 0 {
            say 'Waiting 15min for rate limit...';
            # In real: sleep 900
        }

        say "Publishing $skill...";
        my $commit-ok = git-commit($SKILLS-DIR / $skill);
        if $commit-ok {
            my ($pub-ok, $output) = clawhub-publish($skill);
            say "  {$pub-ok ?? '✓' !! '✗'} $output";
        }
    }
}

sub MAIN(Str :$skill, Bool :$all, Bool :$no-publish, Str :$message) {
    if $skill {
        my $skill-path = $SKILLS-DIR / $skill;
        if $no-publish {
            git-commit($skill-path, $message);
        }
        else {
            git-commit($skill-path, $message);
            clawhub-publish($skill);
        }
    }
    elsif $all {
        batch-publish();
    }
    else {
        say 'Use --skill <name> or --all';
    }
}
