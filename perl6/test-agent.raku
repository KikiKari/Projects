#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "e98f13b8e3ea2fe7c9b9e49f4f5371a3e4f5cd109de515a6a44f833fda804ae1", "source_sha256": "4206ddea85e6e63865388488399d2e874412555d623d8758c0369a860e6a0315", "target_language": "perl6"}
# test-agent.sh — portiert nach perl6
# Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-agent.sh
# auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-agent.sh
# auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-agent.sh
# auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-agent.sh
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

my $api-key = %*ENV<PERPLEXITY_API_KEY> // '';
if $api-key eq '' {
    note 'PERPLEXITY_API_KEY is required';
    exit 1;
}

my $prompt = (@*ARGS.elems && @*ARGS[0] ne '')
    ?? @*ARGS[0]
    !! 'Compare recent open-source LLMs in terms of performance, licensing, and practical use.';

my $tmpdir = %*ENV<TMPDIR> // '';
my $out = ($tmpdir ne '' ?? $tmpdir !! '/tmp') ~ '/perplexity-agent-test.json';

my $payload-proc = run
    'jq', '-nc', '--arg', 'input', $prompt,
    '{preset:"fast-search",input:$input}',
    :out;
my $payload = $payload-proc.out.slurp;
exit($payload-proc.exitcode || 1) if $payload-proc.exitcode != 0;

my $curl-proc = run
    'curl', '-sS', '-o', $out, '-w', '%{http_code}',
    'https://api.perplexity.ai/v1/agent',
    '-H', "Authorization: Bearer $api-key",
    '-H', 'Content-Type: application/json',
    '-d', $payload,
    :out;
my $code = $curl-proc.out.slurp;
exit($curl-proc.exitcode || 1) if $curl-proc.exitcode != 0;

say "agent_http=$code";

my $jq-proc = run
    'jq',
    '{keys: keys, id:(.id // null), status:(.status // null), output_count:((.output // []) | length), error:(.error // null)}',
    $out;
exit($jq-proc.exitcode || 1) if $jq-proc.exitcode != 0;
