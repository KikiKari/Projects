#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "da9b98865f0e76d8668bfbf906e436381ee801db0da8bf0832f068899445f445", "source_sha256": "296d7bf0d3cace886989f316ec627d932e5f8a2dff0be67e37a7b700ce6a1637", "target_language": "perl6"}
# websearch-monitor.sh — portiert nach perl6
# Quelle: shell, OpenClaw@gateway1:scripts/websearch-monitor.sh
# auch in: OpenClaw@gateway2:scripts/websearch-monitor.sh
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

# Web-Suchskript: Server-Monitoring mit Tavily
# Verwendung: ./websearch-monitor.sh [TOPIC]

my $topic = @*ARGS[0] // '';
$topic = 'Linux kernel security updates' unless $topic.chars;

# Sicherheitsnachrichten prüfen
say "Prüfe: $topic";

sub executable-in-path(Str $name --> Bool) {
    for (%*ENV<PATH> // '').split(':') -> $directory {
        my $path = ($directory.chars ?? $directory !! '.') ~ "/$name";
        return True if IO::Path.new($path).x;
    }
    False
}

sub run-jq(Str $filter, Str $input --> Int) {
    my $proc = run 'jq', '-r', $filter, :in, :out, :err;
    $proc.in.print($input);
    $proc.in.close;

    my $output = $proc.out.slurp;
    my $errors = $proc.err.slurp;

    $*OUT.print($output);
    $*ERR.print($errors) if $errors.chars;

    $proc.exitcode // 1
}

if executable-in-path('tvly') {
    my $proc = run 'tvly', 'search', $topic,
        '--topic', 'news',
        '--time-range', 'week',
        '--max-results', '5',
        '--include-answer', 'advanced',
        :out, :err;

    my $output = $proc.out.slurp;
    $proc.err.slurp;

    run-jq('.answer // "Keine Zusammenfassung verfügbar"', $output);
}
else {
    my $query = $topic.trans(' ' => '+');
    my $proc = run 'curl', '-s', "http://localhost:8888/search?q=$query&format=json",
        :out, :err;

    my $output = $proc.out.slurp;
    $proc.err.slurp;

    my $status = run-jq('.results[:3] | .[] | "\(.title)\n\(.url)"', $output);
    say 'SearXNG nicht verfügbar' if $status != 0;
}
