#!/usr/bin/perl
# abstraction-provenance: {"artifact_sha256": "e71a862835ba56c6d264afbb8465476e1c4dbd983813f31c7eec167cdf4cb65c", "source_sha256": "04afaeaf031d1de3a9c71606dba8c1d6ea78b3b575d8ecf94af9256d4dc3886d", "target_language": "perl5"}
# post-nodes-report.js — portiert nach perl5
# Quelle: javascript, OpenClaw@gateway1:scripts/post-nodes-report.js
# auch in: OpenClaw@gateway2:scripts/post-nodes-report.js
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use File::Spec;
use Cwd qw(abs_path);
use JSON;

# Pfade
my $script_dir = dirname(abs_path($0));
my $DASHBOARD_PATH = File::Spec->catfile($script_dir, '..', 'dashboards', 'nodes-overview.md');
my $REPORT_LOG = File::Spec->catfile($script_dir, '..', 'logs', 'nodes-report.log');

# Farbcodes
my %C = (
    green  => "\e[32m",
    yellow => "\e[33m",
    red    => "\e[31m",
    reset  => "\e[0m"
);

sub dirname {
    my ($path) = @_;
    $path =~ s/[\/\\][^\/\\]*$//;
    return $path || '.';
}

sub post_report {
    my $content;
    eval {
        open my $fh, '<:encoding(UTF-8)', $DASHBOARD_PATH or die "Cannot read file: $!";
        local $/;
        $content = <$fh>;
        close $fh;
    };
    if ($@) {
        print STDERR $C{red} . "❌ Fehler beim Lesen der Dashboard-Datei:" . $C{reset} . " " . $@ . "\n";
        return;
    }

    # Nachricht über OpenClaw message senden
    my $escaped_content = $content;
    $escaped_content =~ s/\\/\\\\/g;
    $escaped_content =~ s/"/\\"/g;
    $escaped_content =~ s/\n/\\n/g;
    $escaped_content =~ s/\$/\\\$/g;
    $escaped_content =~ s/`/\\`/g;

    my $message_cmd = qq(openclaw message send --target=main --message "$escaped_content");

    my $output = qx($message_cmd 2>&1);
    my $exit_code = $? >> 8;

    if ($exit_code == 0) {
        print $C{green} . "✅ Report erfolgreich im 'main'-Channel gepostet." . $C{reset} . "\n";
        append_log("Report posted.");
    } else {
        print STDERR $C{red} . "❌ Fehler beim Senden der Nachricht:" . $C{reset} . " " . $output . "\n";
        append_log("Failed to post: " . $output);
    }
}

sub append_log {
    my ($message) = @_;
    eval {
        open my $log_fh, '>>:encoding(UTF-8)', $REPORT_LOG or die "Cannot open log file: $!";
        my $timestamp = gmtime() . " UTC";
        print $log_fh "[$timestamp] $message\n";
        close $log_fh;
    };
    if ($@) {
        print STDERR "Fehler beim Schreiben ins Log: $@\n";
    }
}

# Hauptausführung
print $C{yellow} . "📤 Sende Nodes-Übersicht in 'main'..." . $C{reset} . "\n";
post_report();
