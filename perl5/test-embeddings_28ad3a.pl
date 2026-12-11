#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "2fe85e5a922bbf7a464c1859ac3e9744c5e6fdd58ef3ea2a04aa99174bd0a5c4", "source_sha256": "28ad3a35010164ac39fa0365d55c13b161321427a1a3be5a36fa3f7c01805c2b", "target_language": "perl5"}
# test-embeddings.sh — portiert nach perl5
# Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-embeddings.sh
# auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-embeddings.sh
# auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-embeddings.sh
# auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-embeddings.sh
# Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use JSON::PP;
use HTTP::Tiny;

if (!defined $ENV{PERPLEXITY_API_KEY} || $ENV{PERPLEXITY_API_KEY} eq '') {
    print STDERR "PERPLEXITY_API_KEY is required\n";
    exit 1;
}

my $out = ($ENV{TMPDIR} // '/tmp') . '/perplexity-embeddings-test.json';

my $json = JSON::PP->new->canonical(1);

my $payload = $json->encode({
    input => [
        "Scientists explore the universe driven by curiosity.",
        "Curiosity compels us to seek explanations, not just observations.",
        "Historical discoveries began with curious questions.",
        "The pursuit of knowledge distinguishes human curiosity from mere stimulus response.",
        "Philosophy examines the nature of curiosity."
    ],
    model => "pplx-embed-v1-4b"
});

my $http = HTTP::Tiny->new;
my $res = $http->post('https://api.perplexity.ai/v1/embeddings', {
    headers => {
        'Authorization' => "Bearer $ENV{PERPLEXITY_API_KEY}",
        'Content-Type'  => 'application/json',
    },
    content => $payload,
});

if ($res->{status} == 599) {
    die "HTTP request failed: $res->{content}\n";
}

my $code = $res->{status};
my $body = $res->{content};

open(my $fh, '>:raw', $out) or die "Cannot open $out: $!";
print $fh $body;
close($fh) or die "Cannot close $out: $!";

print "embeddings_http=${code}\n";

my $data;
eval {
    $data = $json->decode($body);
};
if ($@) {
    die "Failed to parse JSON response: $@\n";
}

sub jq_alt {
    my ($val) = @_;
    return undef if !defined $val;
    return undef if JSON::PP::is_bool($val) && !$val;
    return $val;
}

my @keys = sort keys %$data;
my $model = jq_alt($data->{model});
my $data_arr = jq_alt($data->{data});
$data_arr = [] unless ref($data_arr) eq 'ARRAY';
my $item_count = scalar @$data_arr;
my $first = $data_arr->[0];
my $emb = (ref($first) eq 'HASH' && defined $first->{embedding}) ? $first->{embedding} : [];
$emb = [] unless ref($emb) eq 'ARRAY';
my $first_dim = scalar @$emb;
my $error = jq_alt($data->{error});

my $pretty = JSON::PP->new->pretty->indent_length(2)->space_before(0)->space_after(1);

sub indent_value {
    my ($str) = @_;
    $str =~ s/\n/\n  /g;
    return $str;
}

my $keys_str = indent_value($pretty->encode(\@keys));
my $model_str = defined $model ? indent_value($pretty->encode($model)) : 'null';
my $error_str = defined $error ? indent_value($pretty->encode($error)) : 'null';

print "{\n";
print "  \"keys\": $keys_str,\n";
print "  \"model\": $model_str,\n";
print "  \"item_count\": $item_count,\n";
print "  \"first_dim\": $first_dim,\n";
print "  \"error\": $error_str\n";
print "}\n";
