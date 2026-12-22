#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "0bc84d7d7ef613463e4b7b04b23bfd107bec001b4e332ea664d4eaf344fa517d", "source_sha256": "04afaeaf031d1de3a9c71606dba8c1d6ea78b3b575d8ecf94af9256d4dc3886d", "target_language": "perl6"}
# post-nodes-report.js — portiert nach perl6
# Quelle: javascript, OpenClaw@gateway1:scripts/post-nodes-report.js
# auch in: OpenClaw@gateway2:scripts/post-nodes-report.js
# Erzeugt: 2026-12-22 durch ABSTRACTIONS_MANAGER.py

use v6.d;

# Pfade
my $DASHBOARD_PATH = $*PROGRAM.parent.parent.add('dashboards/nodes-overview.md').absolute;
my $REPORT_LOG = $*PROGRAM.parent.parent.add('logs/nodes-report.log').absolute;

# Farbcodes
my %C = (
    green  => "\x1b[32m",
    yellow => "\x1b[33m",
    red    => "\x1b[31m",
    reset  => "\x1b[0m"
);

sub post-report() {
    my $content;
    try {
        $content = $DASHBOARD_PATH.IO.slurp(:enc<utf8>);
        CATCH {
            default {
                note "%C<red>❌ Fehler beim Lesen der Dashboard-Datei:%C<reset> {.message}";
                return;
            }
        }
    }

    # Nachricht über OpenClaw message senden
    # JSON.stringify mit escaped newlines für Shell
    my $escaped = $content.subst("\n", "\\n", :g).subst('"', '\\"', :g);
    my $message-cmd = qq:to/END/;
        openclaw message send --target=main --message "$escaped"
    END

    try {
        my $proc = run $message-cmd.split(' '), :out, :err, :merge;
        if $proc.exitcode == 0 {
            say "%C<green>✅ Report erfolgreich im 'main'-Channel gepostet.%C<reset>";
            $REPORT_LOG.IO.append: "[{DateTime.now.iso8601}] Report posted.\n";
        } else {
            note "%C<red>❌ Fehler beim Senden der Nachricht:%C<reset> {$proc.err.slurp(:enc<utf8>)}";
            $REPORT_LOG.IO.append: "[{DateTime.now.iso8601}] Failed to post: {$proc.err.slurp(:enc<utf8>)}\n";
        }
        CATCH {
            default {
                note "%C<red>❌ Fehler beim Senden der Nachricht:%C<reset> {.message}";
                $REPORT_LOG.IO.append: "[{DateTime.now.iso8601}] Failed to post: {.message}\n";
            }
        }
    }
}

# Hauptausführung
say "%C<yellow>📤 Sende Nodes-Übersicht in 'main'...%C<reset>";
post-report();
