#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "076efb50da2086a7d71f74779f56f2d1f9b07093e071315520d99a8ec8fd6184", "source_sha256": "a59c9e03ad5a927583611eea9bd6fd83fb11bd66e4b173fac2b618510f6c6b2e", "target_language": "perl6"}
# test-search.sh — portiert nach perl6
# Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-search.sh
# auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-search.sh
# auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-search.sh
# auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-search.sh
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

my $api-key = %*ENV<PERPLEXITY_API_KEY>;
unless $api-key.defined && $api-key ne '' {
    note 'PERPLEXITY_API_KEY is required';
    exit 1;
}

my $query = @*ARGS[0] // '';
$query = 'Perplexity API Platform' if $query eq '';

my $max-results = %*ENV<PERPLEXITY_MAX_RESULTS> // '';
$max-results = '3' if $max-results eq '';

my $max-tokens-per-page = %*ENV<PERPLEXITY_MAX_TOKENS_PER_PAGE> // '';
$max-tokens-per-page = '256' if $max-tokens-per-page eq '';

my $tmpdir = %*ENV<TMPDIR> // '';
$tmpdir = '/tmp' if $tmpdir eq '';
my $out = "$tmpdir/perplexity-search-test.json";

my $json-process = run(
    'jq',
    '-nc',
    '--arg', 'query', $query,
    '--argjson', 'max_results', $max-results,
    '--argjson', 'max_tokens_per_page', $max-tokens-per-page,
    '{query:$query,max_results:$max_results,max_tokens_per_page:$max_tokens_per_page}',
    :out
);
my $body = $json-process.out.slurp;
exit $json-process.exitcode if $json-process.exitcode != 0;

my $curl-process = run(
    'curl',
    '-sS',
    '-o', $out,
    '-w', '%{http_code}',
    '-X', 'POST',
    'https://api.perplexity.ai/search',
    '-H', "Authorization: Bearer $api-key",
    '-H', 'Content-Type: application/json',
    '-d', $body,
    :out
);
my $code = $curl-process.out.slurp;
exit $curl-process.exitcode if $curl-process.exitcode != 0;

say "search_http=$code";

my $jq-process = run(
    'jq',
    '{keys: keys, result_count: ((.results // .data // []) | length), first: ((.results // .data // [])[0] // null)}',
    $out
);
exit $jq-process.exitcode if $jq-process.exitcode != 0;
