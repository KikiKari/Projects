#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "4a3f3faa89c77ad71a711da42b4bce6d1a1f451985cd900acb72df09aa7a336e", "source_sha256": "bdae82d3ec0fc4e8614fc802f7059942e7aba36bab0cd06bdf01f8376c3c863c", "target_language": "perl5"}
# sync_status.py — portiert nach perl5
# Quelle: python, OpenClaw@gateway1:skills/sync-utils/scripts/sync_status.py
# auch in: OpenClaw@gateway2:skills/sync-utils/scripts/sync_status.py
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use utf8;

use File::Find;
use File::Spec;
use JSON::PP;
use POSIX qw(strftime);
use Time::HiRes ();

binmode STDOUT, ':encoding(UTF-8)';

my $CLAWHUB_DIR = '/home/openclaw/.openclaw/workspace/skills';
my $GIT_DIR     = '/home/openclaw/.openclaw/workspace/git/skills';
my $STATE_FILE  = '/home/openclaw/.openclaw/workspace/db/sync_state.json';

sub format_time {
    my ($timestamp) = @_;
    return strftime('%Y-%m-%d %H:%M:%S', localtime($timestamp));
}

sub latest_file_mtime {
    my ($root, $exclude_git) = @_;
    my $latest;

    File::Find::find(
        {
            no_chdir => 1,
            wanted   => sub {
                my $path = $File::Find::name;
                return unless -f $path;
                return if $exclude_git && index($path, '.git') >= 0;

                my @stat = Time::HiRes::stat($path);
                die "stat failed for $path: $!" unless @stat;
                $latest = $stat[9] if !defined($latest) || $stat[9] > $latest;
            },
        },
        $root
    );

    die "No files found under $root" unless defined $latest;
    return $latest;
}

sub check_skill_status {
    my ($skill_name) = @_;

    my $clawhub_path = File::Spec->catdir($CLAWHUB_DIR, $skill_name);
    my $git_path     = File::Spec->catdir($GIT_DIR, $skill_name);
    my $in_clawhub   = -e $clawhub_path ? JSON::PP::true : JSON::PP::false;
    my $in_git       = -e $git_path     ? JSON::PP::true : JSON::PP::false;

    my $status = {
        name          => $skill_name,
        in_clawhub    => $in_clawhub,
        in_git        => $in_git,
        has_git_repo  => (-e File::Spec->catdir($git_path, '.git') && -e $git_path)
                         ? JSON::PP::true
                         : JSON::PP::false,
        status        => 'unknown',
        last_modified => {},
    };

    if ($in_clawhub && !$in_git) {
        $status->{status} = 'only_clawhub';
    }
    elsif ($in_git && !$in_clawhub) {
        $status->{status} = 'only_git';
    }
    elsif ($in_clawhub && $in_git) {
        eval {
            my $clawhub_mtime = latest_file_mtime($clawhub_path, 0);
            my $git_mtime     = latest_file_mtime($git_path, 1);

            $status->{last_modified}{clawhub} = format_time($clawhub_mtime);
            $status->{last_modified}{git}     = format_time($git_mtime);

            if (abs($clawhub_mtime - $git_mtime) < 60) {
                $status->{status} = 'synced';
            }
            elsif ($clawhub_mtime > $git_mtime) {
                $status->{status} = 'clawhub_newer';
            }
            else {
                $status->{status} = 'git_newer';
            }
            1;
        } or do {
            $status->{status} = 'error';
        };
    }

    return $status;
}

sub skip_json_value {
    my ($text, $position) = @_;
    my $length = length($text);

    while ($position < $length && substr($text, $position, 1) =~ /\s/) {
        ++$position;
    }
    return $position if $position >= $length;

    my $first = substr($text, $position, 1);
    if ($first eq '"' || $first eq '{' || $first eq '[') {
        my @stack;
        my $in_string = 0;
        my $escaped   = 0;

        if ($first eq '"') {
            $in_string = 1;
        }
        else {
            push @stack, $first eq '{' ? '}' : ']';
        }
        ++$position;

        while ($position < $length) {
            my $char = substr($text, $position, 1);
            if ($in_string) {
                if ($escaped) {
                    $escaped = 0;
                }
                elsif ($char eq '\\') {
                    $escaped = 1;
                }
                elsif ($char eq '"') {
                    $in_string = 0;
                    return $position + 1 unless @stack;
                }
            }
            elsif ($char eq '"') {
                $in_string = 1;
            }
            elsif ($char eq '{') {
                push @stack, '}';
            }
            elsif ($char eq '[') {
                push @stack, ']';
            }
            elsif (($char eq '}' || $char eq ']') && @stack) {
                pop @stack;
                return $position + 1 unless @stack;
            }
            ++$position;
        }
        return $position;
    }

    while ($position < $length) {
        my $char = substr($text, $position, 1);
        last if $char eq ',' || $char eq '}' || $char eq ']' || $char =~ /\s/;
        ++$position;
    }
    return $position;
}

sub ordered_object_keys_at {
    my ($text, $position) = @_;
    my $length = length($text);
    my @keys;

    while ($position < $length && substr($text, $position, 1) =~ /\s/) {
        ++$position;
    }
    return \@keys unless substr($text, $position, 1) eq '{';
    ++$position;

    while ($position < $length) {
        while ($position < $length
            && substr($text, $position, 1) =~ /[\s,]/) {
            ++$position;
        }
        last if $position >= $length || substr($text, $position, 1) eq '}';

        my $key_start = $position;
        my $key_end = skip_json_value($text, $key_start);
        my $key_token = substr($text, $key_start, $key_end - $key_start);
        my $key = JSON::PP->new->decode($key_token);
        push @keys, $key;

        $position = $key_end;
        while ($position < $length && substr($text, $position, 1) =~ /\s/) {
            ++$position;
        }
        ++$position if substr($text, $position, 1) eq ':';
        $position = skip_json_value($text, $position);
    }

    return \@keys;
}

sub ordered_last_sync_keys {
    my ($text) = @_;
    my $length = length($text);
    my $position = 0;

    while ($position < $length && substr($text, $position, 1) =~ /\s/) {
        ++$position;
    }
    return [] unless substr($text, $position, 1) eq '{';
    ++$position;

    while ($position < $length) {
        while ($position < $length
            && substr($text, $position, 1) =~ /[\s,]/) {
            ++$position;
        }
        last if $position >= $length || substr($text, $position, 1) eq '}';

        my $key_start = $position;
        my $key_end = skip_json_value($text, $key_start);
        my $key_token = substr($text, $key_start, $key_end - $key_start);
        my $key = JSON::PP->new->decode($key_token);

        $position = $key_end;
        while ($position < $length && substr($text, $position, 1) =~ /\s/) {
            ++$position;
        }
        ++$position if substr($text, $position, 1) eq ':';
        while ($position < $length && substr($text, $position, 1) =~ /\s/) {
            ++$position;
        }

        if ($key eq 'last_sync' && substr($text, $position, 1) eq '{') {
            return ordered_object_keys_at($text, $position);
        }

        $position = skip_json_value($text, $position);
    }

    return [];
}

sub main {
    print '=' x 80, "\n";
    print "ClawHub ↔ Git Sync Status\n";
    print '=' x 80, "\n";
    print 'Zeitpunkt: ', format_time(time()), "\n\n";

    my %all_skills;
    for my $root ($CLAWHUB_DIR, $GIT_DIR) {
        next unless -e $root;
        opendir(my $directory, $root) or die "Cannot open $root: $!";
        while (my $name = readdir($directory)) {
            next if $name =~ /^\./;
            my $path = File::Spec->catdir($root, $name);
            $all_skills{$name} = 1 if -d $path;
        }
        closedir($directory) or die "Cannot close $root: $!";
    }

    my %categories = map { $_ => [] } qw(
        synced clawhub_newer git_newer only_clawhub only_git error
    );

    for my $skill (sort keys %all_skills) {
        my $status = check_skill_status($skill);
        push @{ $categories{$status->{status}} }, $status;
    }

    my $total = scalar keys %all_skills;
    print "📊 Gesamt: $total Skills\n\n";

    if (@{ $categories{synced} }) {
        print "✅ Synchronisiert (" . scalar(@{ $categories{synced} }) . ")\n";
        print "   - $_->{name}\n" for @{ $categories{synced} };
        print "\n";
    }

    if (@{ $categories{clawhub_newer} }) {
        print "🔄 ClawHub neuer (" . scalar(@{ $categories{clawhub_newer} }) . ")\n";
        for my $item (@{ $categories{clawhub_newer} }) {
            print "   - $item->{name} (ClawHub: $item->{last_modified}{clawhub})\n";
        }
        print "\n";
    }

    if (@{ $categories{git_newer} }) {
        print "🔄 Git neuer (" . scalar(@{ $categories{git_newer} }) . ")\n";
        for my $item (@{ $categories{git_newer} }) {
            print "   - $item->{name} (Git: $item->{last_modified}{git})\n";
        }
        print "\n";
    }

    if (@{ $categories{only_clawhub} }) {
        print "📦 Nur in ClawHub (" . scalar(@{ $categories{only_clawhub} }) . ")\n";
        print "   - $_->{name}\n" for @{ $categories{only_clawhub} };
        print "\n";
    }

    if (@{ $categories{only_git} }) {
        print "📁 Nur in Git (" . scalar(@{ $categories{only_git} }) . ")\n";
        print "   - $_->{name}\n" for @{ $categories{only_git} };
        print "\n";
    }

    if (@{ $categories{error} }) {
        print "❌ Fehler (" . scalar(@{ $categories{error} }) . ")\n";
        print "   - $_->{name}\n" for @{ $categories{error} };
        print "\n";
    }

    if (-e $STATE_FILE) {
        open(my $file, '<:encoding(UTF-8)', $STATE_FILE)
            or die "Cannot open $STATE_FILE: $!";
        local $/;
        my $raw_state = <$file>;
        close($file) or die "Cannot close $STATE_FILE: $!";

        my $state = JSON::PP->new->decode($raw_state);
        my $last_sync = ref($state) eq 'HASH' ? $state->{last_sync} : undef;
        if (defined $last_sync) {
            die "last_sync must be an object" unless ref($last_sync) eq 'HASH';
            my $last_runs = ordered_last_sync_keys($raw_state);
            print "📅 Letzter automatischer Sync: $last_runs->[-1]\n"
                if @$last_runs;
        }
    }

    print '=' x 80, "\n";
}

main() unless caller;
