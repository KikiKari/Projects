#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "8177c1e904cbe87721746e2b5d88088f3c5e5e6c8080d4aa8dac624afa647f59", "source_sha256": "a59c9e03ad5a927583611eea9bd6fd83fb11bd66e4b173fac2b618510f6c6b2e", "target_language": "perl5"}
# test-search.sh — portiert nach perl5
# Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-search.sh
# auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-search.sh
# auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-search.sh
# auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-search.sh
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;

use HTTP::Tiny;
use JSON::PP;
use File::Spec;

my $api_key = $ENV{PERPLEXITY_API_KEY};
die "PERPLEXITY_API_KEY is required\n" unless defined($api_key) && length($api_key);

my $query = defined($ARGV[0]) && length($ARGV[0])
    ? $ARGV[0]
    : 'Perplexity API Platform';

my $max_results = defined($ENV{PERPLEXITY_MAX_RESULTS}) && length($ENV{PERPLEXITY_MAX_RESULTS})
    ? $ENV{PERPLEXITY_MAX_RESULTS}
    : '3';

my $max_tokens_per_page = defined($ENV{PERPLEXITY_MAX_TOKENS_PER_PAGE}) && length($ENV{PERPLEXITY_MAX_TOKENS_PER_PAGE})
    ? $ENV{PERPLEXITY_MAX_TOKENS_PER_PAGE}
    : '256';

my $tmpdir = defined($ENV{TMPDIR}) && length($ENV{TMPDIR}) ? $ENV{TMPDIR} : '/tmp';
my $out = File::Spec->catfile($tmpdir, 'perplexity-search-test.json');

my $json = JSON::PP->new->utf8;
my $max_results_value = eval { $json->decode($max_results) };
die "Invalid JSON for PERPLEXITY_MAX_RESULTS: $@" if $@;

my $max_tokens_value = eval { $json->decode($max_tokens_per_page) };
die "Invalid JSON for PERPLEXITY_MAX_TOKENS_PER_PAGE: $@" if $@;

my $request_body = $json->encode({
    query                  => $query,
    max_results            => $max_results_value,
    max_tokens_per_page    => $max_tokens_value,
});

my $response = HTTP::Tiny->new->post(
    'https://api.perplexity.ai/search',
    {
        headers => {
            Authorization  => "Bearer $api_key",
            'Content-Type' => 'application/json',
        },
        content => $request_body,
    },
);

die "curl: request failed\n" if $response->{status} == 599;

open my $fh, '>:raw', $out or die "Cannot write $out: $!\n";
print {$fh} $response->{content} or die "Cannot write $out: $!\n";
close $fh or die "Cannot close $out: $!\n";

printf "search_http=%03d\n", $response->{status};

my $data = eval { $json->decode($response->{content}) };
die "Invalid JSON response: $@" if $@;

die "jq: Cannot index response with string \"results\"\n"
    unless !defined($data) || ref($data) eq 'HASH';

my $results = ref($data) eq 'HASH' ? $data->{results} : undef;
if (!defined($results) || (JSON::PP::is_bool($results) && !$results)) {
    $results = ref($data) eq 'HASH' ? $data->{data} : undef;
}
if (!defined($results) || (JSON::PP::is_bool($results) && !$results)) {
    $results = [];
}

my @keys;
if (ref($data) eq 'HASH') {
    @keys = sort keys %{$data};
} elsif (ref($data) eq 'ARRAY') {
    @keys = (0 .. $#{$data});
} else {
    die "jq: Cannot iterate over response to get keys\n";
}

my $result_count;
if (ref($results) eq 'ARRAY') {
    $result_count = scalar @{$results};
} elsif (ref($results) eq 'HASH') {
    $result_count = scalar keys %{$results};
} elsif (!defined($results)) {
    $result_count = 0;
} elsif (!ref($results)) {
    $result_count = length($results);
} else {
    die "jq: Cannot get length of results\n";
}

my $first;
if (ref($results) eq 'ARRAY') {
    $first = @{$results} ? $results->[0] : undef;
} elsif (!ref($results) && defined($results)) {
    $first = length($results) ? substr($results, 0, 1) : undef;
} elsif (ref($results) eq 'HASH') {
    die "jq: Cannot index object with number 0\n";
}

$first = undef if JSON::PP::is_bool($first) && !$first;

my $encode = JSON::PP->new->utf8;
my $keys_json = $encode->encode(\@keys);
my $count_json = $encode->encode($result_count);
my $first_json = $encode->encode($first);

print "{\"keys\":$keys_json,\"result_count\":$count_json,\"first\":$first_json}\n";
