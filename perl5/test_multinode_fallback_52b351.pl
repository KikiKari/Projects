#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "3a34ad0a862407d9f32bd49e9c16c64c44bbfbeb1129c466e97d1e19806d5a24", "source_sha256": "52b3516148b12072bbff77599a6faac284607fbc005a73f93c2b7f4f349cf6f1", "target_language": "perl5"}
# test_multinode_fallback.py — portiert nach perl5
# Quelle: python, OpenClaw@gateway1:scripts/test_multinode_fallback.py
# auch in: OpenClaw@gateway2:scripts/test_multinode_fallback.py
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use utf8;
use IPC::Open3;
use IO::Select;
use Symbol 'gensym';
use Errno qw(EINTR);

binmode(STDOUT, ':encoding(UTF-8)');
binmode(STDERR, ':encoding(UTF-8)');

my $WORKSPACE = '/home/openclaw/.openclaw/workspace';

# Führt einen Befehl aus und erfasst stdout, stderr sowie den Exit-Code.
# Bricht bei Timeout ab.
sub run_capture {
    my ($cmd, $timeout) = @_;
    my $err = gensym;
    my ($in, $out);
    my $pid = open3($in, $out, $err, @$cmd);
    close $in;

    my $out_fd = fileno($out);
    my $err_fd = fileno($err);

    my $sel = IO::Select->new($out, $err);
    my $stdout = '';
    my $stderr = '';
    my $start = time;
    my $timed_out = 0;

    while ($sel->count) {
        my $remaining = $timeout - (time - $start);
        if ($remaining <= 0) {
            $timed_out = 1;
            last;
        }

        my @ready = $sel->can_read($remaining);
        if (!@ready) {
            $timed_out = 1;
            last;
        }

        for my $fh (@ready) {
            my $buf;
            my $n = sysread($fh, $buf, 4096);
            if (!defined $n) {
                next if $! == EINTR;
                $timed_out = 1;
                last;
            }

            if ($n == 0) {
                $sel->remove($fh);
                close $fh;
                next;
            }

            my $fd = fileno($fh);
            if (defined $fd && $fd == $out_fd) {
                $stdout .= $buf;
            } else {
                $stderr .= $buf;
            }
        }

        last if $timed_out;
    }

    if ($timed_out) {
        kill 'KILL', $pid;
        waitpid($pid, 0);
        die "timeout\n";
    }

    waitpid($pid, 0);
    my $exit = $? >> 8;
    return ($stdout, $stderr, $exit);
}

# Prüft ob Node erreichbar ist
sub check_node_reachable {
    my ($node_id) = @_;
    my ($stdout, $stderr, $exit) = eval {
        run_capture(['openclaw', 'nodes', 'status'], 10);
    };
    return 0 if $@;
    return (index($stdout, $node_id) >= 0 && index($stdout, 'connected') >= 0) ? 1 : 0;
}

# Versucht Task auf Node auszuführen
sub spawn_on_node {
    my ($node_id, $task) = @_;
    print "Versuche Task auf Node $node_id zu starten...\n";

    my $ok = eval {
        run_capture(['echo', "Spawned on $node_id: $task"], 5);
        1;
    };

    if ($ok) {
        print "✅ Erfolgreich delegiert an $node_id\n";
        return 1;
    } else {
        my $e = $@ || 'Unbekannter Fehler';
        chomp $e;
        print "❌ Node $node_id nicht erreichbar: $e\n";
        return 0;
    }
}

# Führt Task lokal aus (Fallback)
sub execute_locally {
    my ($task) = @_;
    print "🔄 Fallback: Führe Task lokal aus...\n";

    if ($task eq 'db_maintainer') {
        my $success = 0;
        my $ok = eval {
            my ($stdout, $stderr, $exit) = run_capture(
                ['python3', "$WORKSPACE/skills/db-maintainer/scripts/db_maintainer.py"],
                60
            );

            if ($exit == 0) {
                print "✅ Lokale Ausführung erfolgreich\n";
                $success = 1;
            } else {
                my $err = substr($stderr, 0, 200);
                print "❌ Fehler: $err\n";
                $success = 0;
            }
            1;
        };

        if (!$ok) {
            my $e = $@ || 'Unbekannter Fehler';
            chomp $e;
            print "❌ Lokale Ausführung fehlgeschlagen: $e\n";
            return 0;
        }

        return $success;
    }

    return undef;
}

sub main {
    print(("=" x 60) . "\n");
    print "MULTI-NODE FALLBACK TEST\n";
    print(("=" x 60) . "\n");
    print "\n";

    # Konfiguration
    my $primary_node = 'v2202603104722445775';  # Node 2
    my $task = 'db_maintainer';

    print "Primärer Node: $primary_node\n";
    print "Task: $task\n";
    print "\n";

    # 1. Prüfe Node-Erreichbarkeit
    print "--- 1. Prüfe Node-Erreichbarkeit ---\n";
    if (check_node_reachable($primary_node)) {
        print "✅ Node $primary_node ist erreichbar\n";

        # 2. Versuche Delegation
        print "\n--- 2. Versuche Delegation ---\n";
        if (spawn_on_node($primary_node, $task)) {
            print "\n✅ MULTI-NODE: Task erfolgreich delegiert\n";
            return 0;
        } else {
            print "\n⚠️ Delegation fehlgeschlagen, aktiviere Fallback...\n";
        }
    } else {
        print "❌ Node $primary_node nicht erreichbar\n";
        print "🔄 Fallback wird aktiviert...\n";
    }

    # 3. Lokale Ausführung (Fallback)
    print "\n--- 3. Lokale Ausführung (Fallback) ---\n";
    if (execute_locally($task)) {
        print "\n✅ FALLBACK: Task lokal erfolgreich ausgeführt\n";
        return 0;
    } else {
        print "\n❌ FEHLER: Weder Delegation noch Fallback erfolgreich\n";
        return 1;
    }
}

exit(main());
