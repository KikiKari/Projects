#!/usr/bin/perl
# abstraction-provenance: {"artifact_sha256": "77c98fe8c9bdf935f15647f5108530081cebb68aceba414a56f124f018916bfe", "source_sha256": "296d7bf0d3cace886989f316ec627d932e5f8a2dff0be67e37a7b700ce6a1637", "target_language": "perl5"}
# websearch-monitor.sh — portiert nach perl5
# Quelle: shell, OpenClaw@gateway1:scripts/websearch-monitor.sh
# auch in: OpenClaw@gateway2:scripts/websearch-monitor.sh
# Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;

# Web Search Script: Server-Monitoring mit Tavily
# Verwendung: ./websearch-monitor.pl [TOPIC]

my $topic = (@ARGV && $ARGV[0] ne '') ? $ARGV[0] : "Linux kernel security updates";

# Security-News prüfen
print "Prüfe: $topic\n";

sub shell_quote {
    my ($s) = @_;
    $s =~ s/'/'\\''/g;
    return "'$s'";
}

# Versuche zuerst Tavily CLI
my $tvly_path = qx{command -v tvly 2>/dev/null};
chomp $tvly_path;

if ($tvly_path ne '') {
    my $jq_filter = '.answer // "Keine Zusammenfassung verfügbar"';
    my $cmd = "tvly search " . shell_quote($topic)
        . " --topic news --time-range week --max-results 5 --include-answer advanced 2>/dev/null"
        . " | jq -r " . shell_quote($jq_filter);
    my $out = qx{$cmd};
    print $out;
} else {
    # Fallback zu einfacher Web-Suche
    my $q = $topic;
    $q =~ s/ /+/g;
    my $url = "http://localhost:8888/search?q=${q}&format=json";
    my $jq_filter = '.results[:3] | .[] | "\(.title)\n\(.url)"';
    my $cmd = "curl -s " . shell_quote($url)
        . " 2>/dev/null | jq -r " . shell_quote($jq_filter)
        . " || echo " . shell_quote("SearXNG nicht verfügbar");
    my $out = qx{$cmd};
    print $out;
}
