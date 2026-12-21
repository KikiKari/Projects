#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "2c6b90bd4098f417f25364c8e68a3079680e335b7aabc9332af5821cd055b705", "source_sha256": "7ac46577dfb6ea1fb119478c7aab547910e5cce2c4868cc6361d70c8a9d6891f", "target_language": "perl6"}
# websearch-research.sh — portiert nach perl6
# Quelle: shell, OpenClaw@gateway2:scripts/websearch-research.sh
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

# Websuch-Skript: Tiefgehende Recherche für Incidents
# Verwendung: ./websearch-research.sh "Beschreibung des Problems"

my @args = @*ARGS;
my $query = @args[0] // '';
my $output-dir = @args[1] // './research';
$output-dir = './research' unless $output-dir.chars;

unless $query.chars {
    $*OUT.print("Verwendung: $*PROGRAM-NAME \"Problem Beschreibung\" [OUTPUT_DIR]\n");
    exit 1;
}

run('mkdir', '-p', $output-dir);

sub command-output(*@command --> Str) {
    my $proc = run(|@command, :out);
    $proc.out.slurp.chomp;
}

my $stamp = command-output('date', '+%Y%m%d_%H%M%S');
my $date = command-output('date');
my $output-file = "$output-dir/incident_$stamp.md";
my $file = $output-file.IO.open(:w);

$file.print("# Incident Research\n");
$file.print("Datum: $date\n");
$file.print("Query: $query\n\n");

sub json-string(Str $value --> Str) {
    my $escaped = '"';

    for $value.ords -> $codepoint {
        given $codepoint {
            when 0x22 { $escaped ~= '\\"'; }
            when 0x5c { $escaped ~= '\\\\'; }
            when 0x08 { $escaped ~= '\\b'; }
            when 0x0c { $escaped ~= '\\f'; }
            when 0x0a { $escaped ~= '\\n'; }
            when 0x0d { $escaped ~= '\\r'; }
            when 0x09 { $escaped ~= '\\t'; }
            when * < 0x20 { $escaped ~= sprintf('\\u%04x', $codepoint); }
            default { $escaped ~= $codepoint.chr; }
        }
    }

    $escaped ~ '"'
}

sub response-content(Str $body --> Str) {
    my $curl = run(
        'curl',
        '-s',
        '-X', 'POST',
        'https://openrouter.ai/api/v1/chat/completions',
        '-H', "Authorization: Bearer {$*ENV<OPENROUTER_API_KEY> // ''}",
        |($body.starts-with('EXA:') ?? ('-H', 'Content-Type: application/json') !! ()),
        '-d', ($body.starts-with('EXA:') ?? $body.substr(4) !! $body),
        :out,
        :err
    );

    my $raw = $curl.out.slurp;
    $curl.err.slurp;

    my $jq = run(
        'jq',
        '-r',
        '.choices[0].message.content // "Keine Ergebnisse"',
        :in,
        :out
    );
    $jq.in.print($raw);
    $jq.in.close;
    $jq.out.slurp;
}

# 1. EXA für schnelle Recherche
$file.print("## 1. Schnelle Recherche (EXA)\n");
my $exa-body = '{"model":"openai/gpt-5.4-mini","messages":[{"role":"user","content":'
    ~ json-string($query)
    ~ '}],"plugins":[{"id":"web","engine":"exa","max_results":5}]}';
$file.print(response-content("EXA:$exa-body"));
$file.print("\n---\n");

# 2. Verifizierte Quellen (Perplexity), falls verfügbar
$file.print("## 2. Verifizierte Fakten (Perplexity)\n");
my $perplexity-body = '{"model":"perplexity/sonar:online","messages":[{"role":"user","content":'
    ~ json-string("$query troubleshooting")
    ~ '}]}';
$file.print(response-content($perplexity-body));

$file.close;
$*OUT.print("Gespeichert in: $output-file\n");
