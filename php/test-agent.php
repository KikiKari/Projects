<?php
// abstraction-provenance: {"artifact_sha256": "e59b4a63c45fe3f97606ca30a35d6799373e891feff0912a7d7cb567058227ee", "source_sha256": "4206ddea85e6e63865388488399d2e874412555d623d8758c0369a860e6a0315", "target_language": "php"}
// test-agent.sh — portiert nach php
// Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-agent.sh
// auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-agent.sh
// auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-agent.sh
// auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-agent.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py
$PERPLEXITY_API_KEY = getenv('PERPLEXITY_API_KEY');
if (!$PERPLEXITY_API_KEY) {
    throw new RuntimeException('PERPLEXITY_API_KEY is required');
}

$prompt = $argv[1] ?? 'Compare recent open-source LLMs in terms of performance, licensing, and practical use.';
$out = sys_get_temp_dir() . '/perplexity-agent-test.json';

$data = json_encode(['preset' => 'fast-search', 'input' => $prompt]);
if ($data === false) {
    throw new RuntimeException('JSON encoding failed');
}

$ch = curl_init('https://api.perplexity.ai/v1/agent');
curl_setopt_array($ch, [
    CURLOPT_RETURNTRANSFER => true,
    CURLOPT_FOLLOWLOCATION => true,
    CURLOPT_FAILONERROR => false,
    CURLOPT_HEADER => false,
    CURLOPT_CUSTOMREQUEST => 'POST',
    CURLOPT_POSTFIELDS => $data,
    CURLOPT_HTTPHEADER => [
        "Authorization: Bearer {$PERPLEXITY_API_KEY}",
        'Content-Type: application/json',
    ],
    CURLOPT_FILE => fopen($out, 'w'),
]);

$response = curl_exec($ch);
$httpCode = curl_getinfo($ch, CURLINFO_HTTP_CODE);
curl_close($ch);

echo "agent_http={$httpCode}\n";

$content = file_get_contents($out);
if ($content === false) {
    throw new RuntimeException("Failed to read file: {$out}");
}

$json = json_decode($content, true);
if ($json === null) {
    throw new RuntimeException('Failed to decode JSON response');
}

$output = [
    'keys' => array_keys($json),
    'id' => $json['id'] ?? null,
    'status' => $json['status'] ?? null,
    'output_count' => count($json['output'] ?? []),
    'error' => $json['error'] ?? null
];

echo json_encode($output, JSON_PRETTY_PRINT) . "\n";
