<?php
// abstraction-provenance: {"artifact_sha256": "a3f519f2ae7a5d996ea9411b9afec65fdc02bafcae73ee1fd2a86cca0dbdef9d", "source_sha256": "c0503cc07b1d09d76f48a30dced090d887c9fac1aaf6c35938f3d418b46db72c", "target_language": "php"}
// websearch-research.sh — portiert nach php
// Quelle: shell, OpenClaw@gateway1:scripts/websearch-research.sh
// Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py
// Web Search Script: Deep Research für Incidents
// Verwendung: php websearch-research.php "Beschreibung des Problems" [OUTPUT_DIR]

/**
 * POST-Request an die OpenRouter-API (entspricht "curl -s -X POST ...").
 * Liefert choices[0].message.content bzw. "Keine Ergebnisse" als Fallback
 * (entspricht jq -r '.choices[0].message.content // "Keine Ergebnisse"').
 */
function openRouterChatCompletion(array $payload, string $apiKey): string
{
    $context = stream_context_create([
        'http' => [
            'method'        => 'POST',
            'header'        => "Content-Type: application/json\r\n"
                            . "Authorization: Bearer {$apiKey}\r\n",
            'content'       => json_encode($payload, JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE),
            'ignore_errors' => true,
            'timeout'       => 60,
        ],
    ]);

    // Fehler still ignorieren (entspricht "2>/dev/null")
    $raw = @file_get_contents('https://openrouter.ai/api/v1/chat/completions', false, $context);
    if ($raw === false || $raw === '') {
        return 'Keine Ergebnisse';
    }

    $data = json_decode($raw, true);
    if (!is_array($data)) {
        return 'Keine Ergebnisse';
    }

    // jq-Verhalten: fehlender/null/false-Wert -> Fallback
    $content = $data['choices'][0]['message']['content'] ?? null;
    if ($content === false || !is_scalar($content)) {
        return 'Keine Ergebnisse';
    }

    return (string) $content;
}

// ---------------------------------------------------------------------------

$query = isset($argv[1]) ? (string) $argv[1] : '';
$outputDir = (isset($argv[2]) && $argv[2] !== '') ? (string) $argv[2] : './research';

if ($query === '') {
    echo "Verwendung: {$argv[0]} \"Problem Beschreibung\" [OUTPUT_DIR]\n";
    exit(1);
}

$apiKey = getenv('OPENROUTER_API_KEY');
if ($apiKey === false) {
    $apiKey = '';
}

// mkdir -p
if (!is_dir($outputDir) && !@mkdir($outputDir, 0777, true) && !is_dir($outputDir)) {
    fwrite(STDERR, "Fehler: Verzeichnis konnte nicht angelegt werden: {$outputDir}\n");
    exit(1);
}

$outputFile = $outputDir . '/incident_' . date('Ymd_His') . '.md';

$fh = fopen($outputFile, 'w');
if ($fh === false) {
    fwrite(STDERR, "Fehler: Datei konnte nicht geöffnet werden: {$outputFile}\n");
    exit(1);
}

// Kopf der Datei
fwrite($fh, "# Incident Research\n");
fwrite($fh, 'Datum: ' . date('D M j H:i:s T Y') . "\n");
fwrite($fh, "Query: {$query}\n");
fwrite($fh, "\n");

// 1. EXA für schnelle Recherche
fwrite($fh, "## 1. Schnelle Recherche (EXA)\n");
$exaPayload = [
    'model'    => 'openai/gpt-5.6-terra',
    'messages' => [
        ['role' => 'user', 'content' => $query],
    ],
    'plugins'  => [
        ['id' => 'web', 'engine' => 'exa', 'max_results' => 5],
    ],
];
fwrite($fh, openRouterChatCompletion($exaPayload, $apiKey) . "\n");

fwrite($fh, "\n");
fwrite($fh, "---\n");

// 2. Verifizierte Quellen (Perplexity) falls verfügbar
fwrite($fh, "## 2. Verifizierte Fakten (Perplexity)\n");
$perplexityPayload = [
    'model'    => 'perplexity/sonar:online',
    'messages' => [
        ['role' => 'user', 'content' => $query . ' troubleshooting'],
    ],
];
fwrite($fh, openRouterChatCompletion($perplexityPayload, $apiKey) . "\n");

fwrite($fh, "\n");
fclose($fh);

echo "Gespeichert in: {$outputFile}\n";
exit(0);
