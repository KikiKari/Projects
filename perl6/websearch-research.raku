#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "c04fed59df71e987b30798ba5f857b8ba4b1c48d47fb537818ddec187d4feef0", "source_sha256": "c0503cc07b1d09d76f48a30dced090d887c9fac1aaf6c35938f3d418b46db72c", "target_language": "perl6"}
# websearch-research.sh — portiert nach perl6
# Quelle: shell, OpenClaw@gateway1:scripts/websearch-research.sh
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

# Web Search Script: Deep Research für Incidents
# Verwendung: ./websearch-research.sh "Beschreibung des Problems"

my $query = @*ARGS[0] // '';
my $output-dir = @*ARGS[1] // './research';

if $query eq '' {
    say "Verwendung: $*PROGRAM-NAME \"Problem Beschreibung\" [OUTPUT_DIR]";
    exit 1;
}

run 'mkdir', '-p', $output-dir;

my $timestamp-process = run 'date', '+%Y%m%d_%H%M%S', :out;
my $timestamp = $timestamp-process.out.slurp.trim;
my $date-process = run 'date', :out;
my $date-line = $date-process.out.slurp.trim;
my $output-file = "$output-dir/incident_{$timestamp}.md";

$output-file.IO.spurt(
    "# Incident Research\n" ~
    "Datum: {$date-line}\n" ~
    "Query: {$query}\n\n"
);

sub json-quote(Str $value --> Str) {
    '"' ~ $value.ords.map({
        given $_ {
            when 34 { '\\"' }
            when 92 { '\\\\' }
            when 8  { '\\b' }
            when 9  { '\\t' }
            when 10 { '\\n' }
            when 12 { '\\f' }
            when 13 { '\\r' }
            when 0..31 { sprintf('\\u%04x', $_) }
            default { .chr }
        }
    }).join ~ '"'
}

sub append-output(Str $text) {
    $output-file.IO.spurt($text, :append);
}

sub run-search(Str $model, Str $content, Bool :$exa = False) {
    my $body = '{"model":' ~ json-quote($model) ~
        ',"messages":[{"role":"user","content":' ~ json-quote($content) ~ '}]';

    if $exa {
        $body ~= ',"plugins":[{"id":"web","engine":"exa","max_results":5}]';
    }

    $body ~= '}';

    my @curl-args =
        'curl', '-s', '-X', 'POST',
        'https://openrouter.ai/api/v1/chat/completions',
        '-H', "Authorization: Bearer {$*ENV<OPENROUTER_API_KEY> // ''}";

    @curl-args.push('-H', 'Content-Type: application/json') if $exa;
    @curl-args.push('-d', $body);

    my $curl-process = run |@curl-args, :out, :err;
    my $response = $curl-process.out.slurp;
    $curl-process.err.slurp;

    my $jq-process = run 'jq', '-r',
        '.choices[0].message.content // "Keine Ergebnisse"',
        :in, :out;
    $jq-process.in.print($response);
    $jq-process.in.close;
    append-output($jq-process.out.slurp);
}

# 1. EXA für schnelle Recherche
append-output("## 1. Schnelle Recherche (EXA)\n");
run-search('openai/gpt-5.6-terra', $query, :exa);

append-output("\n---\n");

# 2. Verifizierte Quellen (Perplexity) falls verfügbar
append-output("## 2. Verifizierte Fakten (Perplexity)\n");
run-search('perplexity/sonar:online', "$query troubleshooting");

append-output("\nGespeichert in: {$output-file}\n");
