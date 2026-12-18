#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "e8dd011fb57228e4f3636d95f8f3dabc14864524cd997c54abda29ba55441286", "source_sha256": "9b72cb69e140323c5b1a7fb2297d54571e6dc00329fc26e09bf42f52e6dae2ba", "target_language": "perl5"}
# test-contextualized-embeddings.sh — portiert nach perl5
# Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
# auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
# auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
# auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
# Erzeugt: 2026-12-18 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use JSON::PP;
use HTTP::Tiny;
use File::Spec;

my $api_key = $ENV{PERPLEXITY_API_KEY};
die "PERPLEXITY_API_KEY is required\n" unless defined $api_key && length $api_key;

my $tmpdir = $ENV{TMPDIR} || '/tmp';
my $out = File::Spec->catfile($tmpdir, 'perplexity-contextualized-embeddings-test.json');

my $payload = JSON::PP->new->utf8->canonical->encode({
    input => [[
        "OpenClaw can route web search through Perplexity.",
        "The Perplexity MCP server exposes search and reasoning tools.",
        "Contextualized embeddings improve document chunk retrieval."
    ]],
    model => "pplx-embed-context-v1-4b"
});

my $ua = HTTP::Tiny->new;
my $response = $ua->post(
    'https://api.perplexity.ai/v1/contextualizedembeddings',
    {
        headers => {
            'Authorization' => "Bearer $api_key",
            'Content-Type'  => 'application/json',
        },
        content => $payload,
    }
);

my $code = $response->{status};
my $content = $response->{content};

open my $fh, '>', $out or die "Cannot open $out: $!";
print $fh $content;
close $fh or die "Cannot close $out: $!";

print "contextualized_embeddings_http=${code}\n";

open my $rfh, '<', $out or die "Cannot open $out: $!";
local $/;
my $json_text = <$rfh>;
close $rfh or die "Cannot close $out: $!";

my $data = JSON::PP->new->utf8->decode($json_text);
die "Top-level JSON is not an object\n" unless ref($data) eq 'HASH';

sub jq_default {
    my ($val, $default) = @_;
    return $default if !defined $val;
    return $default if ref($val) eq 'JSON::PP::Boolean' && !$val;
    return $val;
}

sub jq_length {
    my ($val) = @_;
    return 0 if !defined $val;
    if (ref($val) eq 'ARRAY') {
        return scalar @$val;
    } elsif (ref($val) eq 'HASH') {
        return scalar keys %$val;
    } elsif (ref($val) eq 'JSON::PP::Boolean') {
        return 0;
    } else {
        return length($val);
    }
}

my $keys = [ sort keys %$data ];
my $model = jq_default($data->{model}, undef);
my $data_val = jq_default($data->{data}, []);
my $document_count = jq_length($data_val);
my $first = (ref($data_val) eq 'ARRAY' && @$data_val) ? $data_val->[0] : undef;
my $first_data = jq_default(
    (defined $first && ref($first) eq 'HASH') ? $first->{data} : undef,
    []
);
my $first_chunk_count = jq_length($first_data);
my $error = jq_default($data->{error}, undef);

my $summary = {
    keys              => $keys,
    model             => $model,
    document_count    => $document_count,
    first_chunk_count => $first_chunk_count,
    error             => $error,
};

print JSON::PP->new->utf8->canonical->encode($summary), "\n";
