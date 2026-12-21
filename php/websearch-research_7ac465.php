<?php
// abstraction-provenance: {"artifact_sha256": "edac4aeba1e5f4958c83eec82fcd811efc8abaa9a7b031ce0786029496cf90d3", "source_sha256": "7ac46577dfb6ea1fb119478c7aab547910e5cce2c4868cc6361d70c8a9d6891f", "target_language": "php"}
// websearch-research.sh — portiert nach php
// Quelle: shell, OpenClaw@gateway2:scripts/websearch-research.sh
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py
$query = $argv[1] ?? '';
$outputDir = $argv[2] ?? './research';

if ($query === '') {
    echo 'Verwendung: ' . ($argv[0] ?? 'websearch-research.php') . " \"Problem Beschreibung\" [OUTPUT_DIR]\n";
    exit(1);
}

if (!is_dir($outputDir)) {
    mkdir($outputDir, 0777, true);
}

$outputFile = $outputDir . '/incident_' . date('Ymd_His') . '.md';

file_put_contents(
    $outputFile,
    "# Incident Research\n" .
    'Datum: ' . date('D M j H:i:s T Y') . "\n" .
    "Query: {$query}\n\n" .
    "## 1. Schnelle Recherche (EXA)\n"
);

function makeRequest(string $url, string $body, array $headers): string
{
    $context = stream_context_create([
        'http' => [
            'method' => 'POST',
            'header' => implode("\r\n", $headers),
            'content' => $body,
            'ignore_errors' => true,
        ],
    ]);

    $response = @file_get_contents($url, false, $context);
    return $response === false ? '' : $response;
}

function extractContent(string $response): string
{
    $data = json_decode($response, true);

    if (!is_array($data)) {
        return '';
    }

    $content = $data['choices'][0]['message']['content'] ?? 'Keine Ergebnisse';

    if (is_string($content)) {
        return $content;
    }

    if (is_bool($content)) {
        return $content ? 'true' : 'false';
    }

    if (is_array($content) || is_object($content)) {
        return json_encode($content, JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE) ?: '';
    }

    return (string) $content;
}

$apiKey = getenv('OPENROUTER_API_KEY');
$authorization = 'Authorization: Bearer ' . ($apiKey === false ? '' : $apiKey);
$url = 'https://openrouter.ai/api/v1/chat/completions';

$exaBody = json_encode([
    'model' => 'openai/gpt-5.4-mini',
    'messages' => [
        ['role' => 'user', 'content' => $query],
    ],
    'plugins' => [
        ['id' => 'web', 'engine' => 'exa', 'max_results' => 5],
    ],
], JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE);

$exaResponse = makeRequest($url, $exaBody === false ? '' : $exaBody, [
    $authorization,
    'Content-Type: application/json',
]);

file_put_contents($outputFile, extractContent($exaResponse) . "\n\n---\n", FILE_APPEND);

file_put_contents($outputFile, "## 2. Verifizierte Fakten (Perplexity)\n", FILE_APPEND);

$perplexityBody = json_encode([
    'model' => 'perplexity/sonar:online',
    'messages' => [
        ['role' => 'user', 'content' => $query . ' troubleshooting'],
    ],
], JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE);

$perplexityResponse = makeRequest($url, $perplexityBody === false ? '' : $perplexityBody, [
    $authorization,
    'Content-Type: application/x-www-form-urlencoded',
]);

file_put_contents($outputFile, extractContent($perplexityResponse) . "\n", FILE_APPEND);

echo "Gespeichert in: {$outputFile}\n";
