<?php
// abstraction-provenance: {"artifact_sha256": "ba6e12f4780dad65939aa8bab5c53fc574bda7d217205a6b3ad02b6a9d5727c6", "source_sha256": "9b72cb69e140323c5b1a7fb2297d54571e6dc00329fc26e09bf42f52e6dae2ba", "target_language": "php"}
// test-contextualized-embeddings.sh — portiert nach php
// Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
// auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
// auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
// auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py
$perpKey = getenv('PERPLEXITY_API_KEY');
if ($perpKey === false) {
    throw new RuntimeException('PERPLEXITY_API_KEY is required');
}

$outFile = sys_get_temp_dir() . '/perplexity-contextualized-embeddings-test.json';

$payload = [
    'input' => [
        [
            "OpenClaw can route web search through Perplexity.",
            "The Perplexity MCP server exposes search and reasoning tools.",
            "Contextualized embeddings improve document chunk retrieval."
        ]
    ],
    'model' => 'pplx-embed-context-v1-4b'
];

$ch = curl_init();
curl_setopt_array($ch, [
    CURLOPT_URL => 'https://api.perplexity.ai/v1/contextualizedembeddings',
    CURLOPT_RETURNTRANSFER => true,
    CURLOPT_POST => true,
    CURLOPT_HTTPHEADER => [
        'Authorization: Bearer ' . $perpKey,
        'Content-Type: application/json'
    ],
    CURLOPT_POSTFIELDS => json_encode($payload),
    CURLOPT_HEADER => false,
    CURLOPT_FAILONERROR => false
]);

$response = curl_exec($ch);
$httpCode = curl_getinfo($ch, CURLINFO_HTTP_CODE);
curl_close($ch);

if ($response === false) {
    throw new RuntimeException('cURL request failed');
}

file_put_contents($outFile, $response);

echo "contextualized_embeddings_http=" . $httpCode . "\n";

$data = json_decode($response, true);
if (json_last_error() !== JSON_ERROR_NONE) {
    throw new RuntimeException('Invalid JSON response');
}

$firstChunkCount = 0;
if (isset($data['data'][0]['data'])) {
    $firstChunkCount = count($data['data'][0]['data']);
}

$result = [
    'keys' => array_keys($data),
    'model' => $data['model'] ?? null,
    'document_count' => count($data['data'] ?? []),
    'first_chunk_count' => $firstChunkCount,
    'error' => $data['error'] ?? null
];

echo json_encode($result, JSON_PRETTY_PRINT) . "\n";
