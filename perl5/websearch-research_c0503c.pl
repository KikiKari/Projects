#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "56da99faf781f4c7fd55ab2772c9092c147c86f3c5363181cbc1c01b64424395", "source_sha256": "c0503cc07b1d09d76f48a30dced090d887c9fac1aaf6c35938f3d418b46db72c", "target_language": "perl5"}
# websearch-research.sh — portiert nach perl5
# Quelle: shell, OpenClaw@gateway1:scripts/websearch-research.sh
# Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

# Web Search Script: Deep Research für Incidents
# Verwendung: ./websearch-research.pl "Beschreibung des Problems"

use strict;
use warnings;

use POSIX     qw(strftime);
use File::Path qw(make_path);
use JSON::PP  ();

my $QUERY      = $ARGV[0];
my $OUTPUT_DIR = defined $ARGV[1] ? $ARGV[1] : './research';

if (!defined $QUERY || $QUERY eq '') {
    print "Verwendung: $0 \"Problem Beschreibung\" [OUTPUT_DIR]\n";
    exit 1;
}

make_path($OUTPUT_DIR);
my $OUTPUT_FILE = $OUTPUT_DIR . '/incident_'
    . strftime('%Y%m%d_%H%M%S', localtime()) . '.md';

open(my $out, '>', $OUTPUT_FILE)
    or die "Kann $OUTPUT_FILE nicht oeffnen: $!\n";

print {$out} "# Incident Research\n";
print {$out} 'Datum: ', strftime('%a %b %e %H:%M:%S %Z %Y', localtime()), "\n";
print {$out} "Query: $QUERY\n";
print {$out} "\n";

# Hilfsfunktion: POST an OpenRouter, Antwort als String (stderr verworfen)
sub openrouter_post {
    my ($headers, $payload) = @_;

    my @cmd = ('curl', '-s', '-X', 'POST',
               'https://openrouter.ai/api/v1/chat/completions',
               @{$headers},
               '-d', $payload);

    # stderr des Kindprozesses verwerfen (entspricht 2>/dev/null)
    open(my $olderr, '>&', STDERR) or die "Kann STDERR nicht sichern: $!\n";
    open(STDERR, '>', '/dev/null')  or die "Kann STDERR nicht umleiten: $!\n";

    my $response = '';
    if (open(my $fh, '-|', @cmd)) {
        $response = do { local $/; <$fh> };
        close $fh;
    }

    open(STDERR, '>&', $olderr) or die "Kann STDERR nicht wiederherstellen: $!\n";
    close $olderr;

    return $response;
}

# Hilfsfunktion: Inhalt aus der API-Antwort extrahieren (entspricht jq)
sub extract_content {
    my ($json_text) = @_;

    return 'Keine Ergebnisse' unless defined $json_text && length $json_text;

    my $data = eval { JSON::PP::decode_json($json_text) };
    return 'Keine Ergebnisse' if $@ || !ref $data;

    my $content = $data->{choices}[0]{message}{content};
    return defined $content ? $content : 'Keine Ergebnisse';
}

my $api_key = exists $ENV{OPENROUTER_API_KEY} ? $ENV{OPENROUTER_API_KEY} : '';

# 1. EXA für schnelle Recherche
print {$out} "## 1. Schnelle Recherche (EXA)\n";
my $payload_exa = JSON::PP::encode_json({
    model    => 'openai/gpt-5.6-terra',
    messages => [ { role => 'user', content => $QUERY } ],
    plugins  => [ { id => 'web', engine => 'exa', max_results => 5 } ],
});
my $response_exa = openrouter_post(
    [ "Authorization: Bearer $api_key",
      'Content-Type: application/json' ],
    $payload_exa);
print {$out} extract_content($response_exa), "\n";

print {$out} "\n";
print {$out} "---\n";

# 2. Verifizierte Quellen (Perplexity) falls verfügbar
print {$out} "## 2. Verifizierte Fakten (Perplexity)\n";
my $payload_perplexity = JSON::PP::encode_json({
    model    => 'perplexity/sonar:online',
    messages => [ { role => 'user', content => "$QUERY troubleshooting" } ],
});
my $response_perplexity = openrouter_post(
    [ "Authorization: Bearer $api_key" ],
    $payload_perplexity);
print {$out} extract_content($response_perplexity), "\n";

print {$out} "\n";
close $out or die "Kann $OUTPUT_FILE nicht schliessen: $!\n";

print "Gespeichert in: $OUTPUT_FILE\n";
