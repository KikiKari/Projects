#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "fbc72f248ba1139035b55018f5d9e34c11ee4b256da58c77a0a75ea88a764b73", "source_sha256": "7ac46577dfb6ea1fb119478c7aab547910e5cce2c4868cc6361d70c8a9d6891f", "target_language": "perl5"}
# websearch-research.sh — portiert nach perl5
# Quelle: shell, OpenClaw@gateway2:scripts/websearch-research.sh
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use utf8;

use Encode qw(decode);
use File::Path qw(make_path);
use JSON::PP qw(decode_json encode_json);
use POSIX qw(strftime);
use Time::localtime;

my $query = @ARGV ? decode('UTF-8', $ARGV[0]) : '';
my $output_dir = defined $ARGV[1] && length $ARGV[1] ? $ARGV[1] : './research';

if (!length $query) {
    print "Verwendung: $0 \"Problem Beschreibung\" [OUTPUT_DIR]\n";
    exit 1;
}

eval { make_path($output_dir) };
my $timestamp = strftime('%Y%m%d_%H%M%S', localtime);
my $output_file = "$output_dir/incident_${timestamp}.md";

open my $out, '>:encoding(UTF-8)', $output_file
    or die "Kann '$output_file' nicht schreiben: $!\n";

print {$out} "# Incident Research\n";
print {$out} 'Datum: ', strftime('%a %b %e %H:%M:%S %Z %Y', localtime), "\n";
print {$out} "Query: $query\n\n";

sub curl_post {
    my (@args) = @_;
    pipe my $reader, my $writer or return '';

    my $pid = fork();
    return '' unless defined $pid;

    if ($pid == 0) {
        close $reader;
        open STDOUT, '>&', $writer or POSIX::_exit(127);
        close $writer;
        open STDERR, '>', '/dev/null';
        exec { $args[0] } @args;
        POSIX::_exit(127);
    }

    close $writer;
    local $/;
    my $response = <$reader>;
    close $reader;
    waitpid($pid, 0);

    return defined $response ? $response : '';
}

sub append_jq_content {
    my ($out_fh, $response) = @_;
    my $data = eval { decode_json($response) };
    return if $@ || !defined $data || ref($data) ne 'HASH';

    my $content;
    if (ref($data->{choices}) eq 'ARRAY'
        && @{$data->{choices}}
        && ref($data->{choices}[0]) eq 'HASH'
        && ref($data->{choices}[0]{message}) eq 'HASH') {
        $content = $data->{choices}[0]{message}{content};
    }

    if (!defined $content) {
        print {$out_fh} "Keine Ergebnisse\n";
    } elsif (!ref($content)) {
        print {$out_fh} "$content\n";
    } else {
        print {$out_fh} encode_json($content), "\n";
    }
}

my $url = 'https://openrouter.ai/api/v1/chat/completions';
my $api_key = defined $ENV{OPENROUTER_API_KEY} ? $ENV{OPENROUTER_API_KEY} : '';
my $first_body = encode_json({
    model => 'openai/gpt-5.4-mini',
    messages => [{ role => 'user', content => $query }],
    plugins => [{ id => 'web', engine => 'exa', max_results => 5 }],
});

print {$out} "## 1. Schnelle Recherche (EXA)\n";
my $first_response = curl_post(
    'curl', '-s', '-X', 'POST', $url,
    '-H', "Authorization: Bearer $api_key",
    '-H', 'Content-Type: application/json',
    '-d', $first_body,
);
append_jq_content($out, $first_response);

print {$out} "\n---\n";
print {$out} "## 2. Verifizierte Fakten (Perplexity)\n";

my $second_body = encode_json({
    model => 'perplexity/sonar:online',
    messages => [{ role => 'user', content => "$query troubleshooting" }],
});
my $second_response = curl_post(
    'curl', '-s', '-X', 'POST', $url,
    '-H', "Authorization: Bearer $api_key",
    '-d', $second_body,
);
append_jq_content($out, $second_response);

close $out or die "Fehler beim Schreiben von '$output_file': $!\n";

binmode STDOUT, ':encoding(UTF-8)';
print "Gespeichert in: $output_file\n";
