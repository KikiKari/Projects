<?php
// abstraction-provenance: {"artifact_sha256": "d59565dcf4a0c20bfaf469f8469ae0438de422f7579c6efa747c60f7a0546a76", "source_sha256": "28ad3a35010164ac39fa0365d55c13b161321427a1a3be5a36fa3f7c01805c2b", "target_language": "php"}
// test-embeddings.sh — portiert nach php
// Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-embeddings.sh
// auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-embeddings.sh
// auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-embeddings.sh
// auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-embeddings.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py
$perplexityApiKey = getenv('PERPLEXITY_API_KEY');
if ($perplexityApiKey === false) {
    throw new Exception('PERPLEXITY_API_KEY is required');
}

$out = (getenv('TMPDIR') ?: '/tmp') . '/perplexity-embeddings-test.json';

$payload = json_encode([
    'input' => [
        "Scientists explore the universe driven by curiosity.",
        "Curiosity compels us to seek explanations, not just observations.",
        "Historical discoveries began with curious questions.",
        "The pursuit of knowledge distinguishes human curiosity from mere stimulus response.",
        "Philosophy examines the nature of curiosity."
    ],
    'model' => 'pplx-embed-v1-4b'
]);

$ch = curl_init();
curl_setopt($ch, CURLOPT_URL, 'https://api.perplexity.ai/v1/embeddings');
curl_setopt($ch, CURLOPT_RETURNTRANSFER, true);
curl_setopt($ch, CURLOPT_POST, true);
curl_setopt($ch, CURLOPT_POSTFIELDS, $payload);
curl_setopt($ch, CURLOPT_HTTPHEADER, [
    'Authorization: Bearer ' . $perplexityApiKey,
    'Content-Type: application/json'
]);
$response = curl_exec($ch);
$code = curl_getinfo($ch, CURLINFO_HTTP_CODE);
curl_close($ch);

file_put_contents($out, $response);

echo "embeddings_http={$code}\n";

$json = json_decode($response, true);
$result = [
    'keys' => array_keys($json),
    'model' => $json['model'] ?? null,
    'item_count' => count($json['data'] ?? []),
    'first_dim' => count($json['data'][0]['embedding'] ?? []),
    'error' => $json['error'] ?? null
];

echo json_encode($result, JSON_PRETTY_PRINT);

?>
