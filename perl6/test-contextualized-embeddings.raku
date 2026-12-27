#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "37b9866bc4fecb2390c4875745d9fe7840622396cf609c330a23b999a128ad6d", "source_sha256": "9b72cb69e140323c5b1a7fb2297d54571e6dc00329fc26e09bf42f52e6dae2ba", "target_language": "perl6"}
# test-contextualized-embeddings.sh — portiert nach perl6
# Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
# auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
# auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
# auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
# Erzeugt: 2026-12-27 durch ABSTRACTIONS_MANAGER.py

use JSON::Fast;

my $api-key = %*ENV<PERPLEXITY_API_KEY>;
die "PERPLEXITY_API_KEY is required\n" unless $api-key.defined && $api-key.chars;

my $tmpdir = %*ENV<TMPDIR> // '';
$tmpdir = '/tmp' unless $tmpdir.chars;
my $out = "$tmpdir/perplexity-contextualized-embeddings-test.json";

my $payload = to-json({
    input => [[
        "OpenClaw can route web search through Perplexity.",
        "The Perplexity MCP server exposes search and reasoning tools.",
        "Contextualized embeddings improve document chunk retrieval."
    ]],
    model => "pplx-embed-context-v1-4b"
});

my $proc = run(
    'curl',
    '-sS',
    '-o', $out,
    '-w', '%{http_code}',
    '-X', 'POST',
    'https://api.perplexity.ai/v1/contextualizedembeddings',
    '-H', "Authorization: Bearer $api-key",
    '-H', 'Content-Type: application/json',
    '-d', $payload,
    :out
);

my $code = $proc.out.slurp(:close);
die "curl failed with exit code {$proc.exitcode}\n" if $proc.exitcode != 0;

say "contextualized_embeddings_http=$code";

my $response = from-json(slurp $out);

sub json-length($value) {
    return 0 unless $value.defined;
    return $value.elems if $value ~~ Array || $value ~~ Hash;
    return $value.chars if $value ~~ Str;
    return 0;
}

my $data = $response ~~ Hash ?? ($response<data> // []) !! [];
my $first-chunks = [];
if $data ~~ Array && $data.elems {
    my $first = $data[0];
    $first-chunks = $first<data> // [] if $first ~~ Hash;
}

my %summary = (
    keys               => ($response ~~ Hash ?? $response.keys.sort.Array !! []),
    model              => ($response ~~ Hash ?? ($response<model> // Nil) !! Nil),
    document_count     => json-length($data),
    first_chunk_count  => json-length($first-chunks),
    error              => ($response ~~ Hash ?? ($response<error> // Nil) !! Nil)
);

say to-json(%summary, :pretty);
