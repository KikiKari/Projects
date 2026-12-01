<?php
// abstraction-provenance: {"artifact_sha256": "b64628ba426c73fb083bef69fe1be2fc507d9346e788dc5b794b4fbc403ff652", "source_sha256": "a59c9e03ad5a927583611eea9bd6fd83fb11bd66e4b173fac2b618510f6c6b2e", "target_language": "php"}
// test-search.sh — portiert nach php
// Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-search.sh
// auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-search.sh
// auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-search.sh
// auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-search.sh
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py
$apiKey = getenv('PERPLEXITY_API_KEY');
if ($apiKey === false) {
    fwrite(STDERR, "PERPLEXITY_API_KEY is required\n");
    exit(1);
}

$query = $argv[1] ?? 'Perplexity API Platform';
$maxResults = getenv('PERPLEXITY_MAX_RESULTS') ?: 3;
$maxTokensPerPage = getenv('PERPLEXITY_MAX_TOKENS_PER_PAGE') ?: 256;
$tmpDir = getenv('TMPDIR') ?: '/tmp';
$outFile = $tmpDir . '/perplexity-search-test.json';

$data = json_encode([
    'query' => $query,
    'max_results' => (int)$maxResults,
    'max_tokens_per_page' => (int)$maxTokensPerPage
]);

$ch = curl_init();
curl_setopt($ch, CURLOPT_URL, 'https://api.perplexity.ai/search');
curl_setopt($ch, CURLOPT_POST, true);
curl_setopt($ch, CURLOPT_POSTFIELDS, $data);
curl_setopt($ch, CURLOPT_HTTPHEADER, [
    'Authorization: Bearer ' . $apiKey,
    'Content-Type: application/json'
]);
curl_setopt($ch, CURLOPT_RETURNTRANSFER, true);
curl_setopt($ch, CURLOPT_HEADERFUNCTION, function($ch, $header) use (&$headers) {
    $headers[] = $header;
    return strlen($header);
});
$response = curl_exec($ch);
$httpCode = curl_getinfo($ch, CURLINFO_HTTP_CODE);
curl_close($ch);

file_put_contents($outFile, $response);

echo "search_http=" . $httpCode . "\n";

$json = json_decode($response, true);
$results = $json['results'] ?? $json['data'] ?? [];
$first = $results[0] ?? null;

$output = [
    'keys' => array_keys($json),
    'result_count' => count($results),
    'first' => $first
];

echo json_encode($output, JSON_PRETTY_PRINT) . "\n";
