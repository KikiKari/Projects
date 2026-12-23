#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "76f906fc5b36ee92022991dde472eafd58928e10543ca0ebb25f0c9398299856", "source_sha256": "4206ddea85e6e63865388488399d2e874412555d623d8758c0369a860e6a0315", "target_language": "perl5"}
# test-agent.sh — portiert nach perl5
# Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-agent.sh
# auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-agent.sh
# auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-agent.sh
# auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-agent.sh
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;

use IPC::Open3;
use JSON::PP;
use Symbol qw(gensym);

binmode STDOUT, ':encoding(UTF-8)';

my $api_key = $ENV{PERPLEXITY_API_KEY};
die "PERPLEXITY_API_KEY is required\n" unless defined($api_key) && length($api_key);

my $prompt = @ARGV
    ? $ARGV[0]
    : 'Compare recent open-source LLMs in terms of performance, licensing, and practical use.';

my $tmpdir = defined($ENV{TMPDIR}) && length($ENV{TMPDIR}) ? $ENV{TMPDIR} : '/tmp';
my $out = "$tmpdir/perplexity-agent-test.json";

my $request = JSON::PP->new->utf8->encode({
    preset => 'fast-search',
    input  => $prompt,
});

my $stderr = gensym;
my ($curl_in, $curl_out);
my $pid = open3(
    $curl_in,
    $curl_out,
    '>&STDERR',
    'curl',
    '-sS',
    '-o', $out,
    '-w', '%{http_code}',
    'https://api.perplexity.ai/v1/agent',
    '-H', "Authorization: Bearer $api_key",
    '-H', 'Content-Type: application/json',
    '-d', $request,
);
close $curl_in;

my $code = do {
    local $/;
    <$curl_out> // '';
};
close $curl_out;
waitpid($pid, 0);
my $curl_status = $?;

die "curl failed\n" if $curl_status != 0;

print "agent_http=$code\n";

open my $response_fh, '<:raw', $out or die "Cannot open $out: $!\n";
my $response_json = do {
    local $/;
    <$response_fh>;
};
close $response_fh;

my $response = eval { JSON::PP->new->utf8->decode($response_json) };
die "Invalid JSON response: $@" if $@;

sub jq_truthy {
    my ($value) = @_;
    return 0 unless defined $value;
    return 0 if JSON::PP::is_bool($value) && !$value;
    return 1;
}

sub jq_fallback {
    my ($value, $fallback) = @_;
    return jq_truthy($value) ? $value : $fallback;
}

sub jq_keys {
    my ($value) = @_;
    return undef unless defined $value;

    if (ref($value) eq 'HASH') {
        return [sort keys %{$value}];
    }
    if (ref($value) eq 'ARRAY') {
        return [0 .. $#{$value}];
    }
    if (!ref($value) && !looks_like_number($value)) {
        return [0 .. length($value) - 1];
    }

    die "Cannot iterate over number\n";
}

sub looks_like_number {
    my ($value) = @_;
    return defined($value) && $value =~ /\A[+-]?(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d+)?\z/;
}

sub jq_length {
    my ($value) = @_;
    return 0 unless defined $value;

    return scalar @{$value} if ref($value) eq 'ARRAY';
    return scalar keys %{$value} if ref($value) eq 'HASH';
    return length($value) unless ref($value);
    return 0 if JSON::PP::is_bool($value);

    die "Cannot get length of value\n";
}

my $summary = [
    ['keys',         jq_keys($response)],
    ['id',           jq_fallback(ref($response) eq 'HASH' ? $response->{id} : undef, undef)],
    ['status',       jq_fallback(ref($response) eq 'HASH' ? $response->{status} : undef, undef)],
    ['output_count', jq_length(jq_fallback(ref($response) eq 'HASH' ? $response->{output} : undef, []))],
    ['error',        jq_fallback(ref($response) eq 'HASH' ? $response->{error} : undef, undef)],
];

my $encoder = JSON::PP->new->allow_nonref;

sub format_json {
    my ($value, $indent) = @_;
    my $pad = ' ' x $indent;

    if (ref($value) eq 'ARRAY') {
        return '[]' unless @{$value};
        return "[\n"
            . join(",\n", map { (' ' x ($indent + 2)) . format_json($_, $indent + 2) } @{$value})
            . "\n$pad]";
    }

    if (ref($value) eq 'HASH') {
        my @keys = sort keys %{$value};
        return '{}' unless @keys;
        return "{\n"
            . join(",\n", map {
                (' ' x ($indent + 2))
                    . $encoder->encode($_)
                    . ': '
                    . format_json($value->{$_}, $indent + 2)
            } @keys)
            . "\n$pad}";
    }

    return $encoder->encode($value);
}

my @formatted = map {
    (' ' x 2) . $encoder->encode($_->[0]) . ': ' . format_json($_->[1], 2)
} @{$summary};

print "{\n", join(",\n", @formatted), "\n}\n";
