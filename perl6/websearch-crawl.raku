#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "422e348ef3d34a0c381a8de36ce77b1274d588b9d244135e998bf1e44b03b826", "source_sha256": "bc6d9d9211dbadb3ff2a952919516a799d4d9c3806f6937fd3693a9cb500f662", "target_language": "perl6"}
# websearch-crawl.sh — portiert nach perl6
# Quelle: shell, OpenClaw@gateway1:scripts/websearch-crawl.sh
# auch in: OpenClaw@gateway2:scripts/websearch-crawl.sh
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

use JSON::Fast;

my $website-url = @*ARGS[0] // '';
if $website-url eq '' {
    say "Verwendung: {$*PROGRAM-NAME} <URL> [OUTPUT_DIR]";
    exit 1;
}

my $output-dir = (@*ARGS[1] // '').chars ?? @*ARGS[1] !! './crawled';

my $api-key = (%*ENV<FIRECRAWL_API_KEY> // '');
if $api-key eq '' {
    my $env-file = "$*HOME/.openclaw/openclaw.env".IO;
    if $env-file.f {
        my @values;
        for $env-file.lines -> $line {
            next unless $line.contains('OPENROUTER');
            my @fields = $line.split('"', :skip-empty(False));
            @values.push(@fields[1] // $line);
        }
        $api-key = @values.join("\n");
    }
}

run 'mkdir', '-p', $output-dir;

say "Crawling $website-url...";

my $payload = to-json({
    url          => $website-url,
    limit        => 100,
    scrapeOptions => { formats => ['markdown'] },
});

my $crawl-process = run
    'curl', '-s', '-X', 'POST', 'https://api.firecrawl.dev/v1/crawl',
    '-H', "Authorization: Bearer $api-key",
    '-H', 'Content-Type: application/json',
    '-d', $payload,
    :out;

my $crawl-response = $crawl-process.out.slurp;
$crawl-process.out.close;

my $crawl-data;
try {
    $crawl-data = from-json($crawl-response);
}

my $crawl-id = '';
if $crawl-data ~~ Associative && $crawl-data{'id'}.defined {
    $crawl-id = $crawl-data{'id'}.Str;
}

if $crawl-id eq '' {
    say 'Fehler: Crawl konnte nicht gestartet werden';
    if $crawl-data.defined {
        say to-json($crawl-data, :pretty);
    } else {
        say $crawl-response;
    }
    exit 1;
}

say "Crawl ID: $crawl-id";

loop {
    my $status-process = run
        'curl', '-s', "https://api.firecrawl.dev/v1/crawl/$crawl-id",
        '-H', "Authorization: Bearer $api-key",
        :out;

    my $status-response = $status-process.out.slurp;
    $status-process.out.close;

    my $status-data;
    try {
        $status-data = from-json($status-response);
    }

    my $status = 'unknown';
    if $status-data ~~ Associative && $status-data{'status'}.defined {
        $status = $status-data{'status'}.Str;
    }

    say "Status: $status";

    if $status eq 'completed' {
        my $date = Date.today;
        my $filename = sprintf(
            '%04d%02d%02d_crawl.json',
            $date.year,
            $date.month,
            $date.day
        );
        "$output-dir/$filename".IO.spurt($status-response ~ "\n");
        say "Gespeichert in $output-dir";
        last;
    } elsif $status eq 'failed' {
        say 'Crawl fehlgeschlagen';
        exit 1;
    }

    sleep 5;
}
