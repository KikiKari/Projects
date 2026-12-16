<?php
// abstraction-provenance: {"artifact_sha256": "cb26d28198f0fbed8d6d8e7860ece0e5427a0c0e4026de7c59a775f53626ab6a", "source_sha256": "bc6d9d9211dbadb3ff2a952919516a799d4d9c3806f6937fd3693a9cb500f662", "target_language": "php"}
// websearch-crawl.sh — portiert nach php
// Quelle: shell, OpenClaw@gateway1:scripts/websearch-crawl.sh
// auch in: OpenClaw@gateway2:scripts/websearch-crawl.sh
// Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py
// Web Search Script: Website Crawling mit Firecrawl
// Verwendung: php websearch-crawl.php <URL> [OUTPUT_DIR]

/**
 * Führt einen HTTP-Request durch und liefert den Antwortkörper zurück
 * (entspricht einem stillen curl-Aufruf).
 */
function httpRequest(string $method, string $url, array $headers, ?string $body = null): string
{
    $options = [
        'http' => [
            'method'        => $method,
            'header'        => implode("\r\n", $headers),
            'ignore_errors' => true,
        ],
    ];
    if ($body !== null) {
        $options['http']['content'] = $body;
    }

    $response = @file_get_contents($url, false, stream_context_create($options));

    return $response === false ? '' : $response;
}

/**
 * Gibt JSON-Quelltext menschenlesbar aus (entspricht jq '.').
 */
function printJsonPretty(string $json): void
{
    $trimmed = trim($json);
    if ($trimmed === '') {
        return;
    }

    $decoded = json_decode($trimmed);
    if ($decoded === null && $trimmed !== 'null') {
        // Kein gültiges JSON: Rohdaten ausgeben
        echo $json, "\n";
        return;
    }

    echo json_encode(
        $decoded,
        JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE
    ), "\n";
}

/**
 * Ermittelt den API-Schlüssel aus ~/.openclaw/openclaw.env,
 * falls er nicht bereits über die Umgebung gesetzt ist.
 */
function loadApiKeyFromEnvFile(): string
{
    $home = getenv('HOME');
    if ($home === false || $home === '') {
        $home = getenv('USERPROFILE');
    }
    if ($home === false || $home === '') {
        return '';
    }

    $envFile = $home . '/.openclaw/openclaw.env';
    if (!is_file($envFile)) {
        return '';
    }

    $lines = @file($envFile, FILE_IGNORE_NEW_LINES);
    if ($lines === false) {
        return '';
    }

    foreach ($lines as $line) {
        if (strpos($line, 'OPENROUTER') !== false) {
            // Zweites Feld bei Aufteilung an doppelten Anführungszeichen (cut -d'"' -f2)
            $parts = explode('"', $line);
            return $parts[1] ?? '';
        }
    }

    return '';
}

// ---------------------------------------------------------------------------
// Hauptprogramm
// ---------------------------------------------------------------------------

$argv = $argv ?? [];
$scriptName = $argv[0] ?? ($_SERVER['PHP_SELF'] ?? __FILE__);
$websiteUrl = $argv[1] ?? '';
$outputDir = $argv[2] ?? './crawled';

$firecrawlApiKey = getenv('FIRECRAWL_API_KEY');
if ($firecrawlApiKey === false || $firecrawlApiKey === '') {
    $firecrawlApiKey = loadApiKeyFromEnvFile();
}

if ($websiteUrl === '') {
    echo "Verwendung: {$scriptName} <URL> [OUTPUT_DIR]\n";
    exit(1);
}

if (!is_dir($outputDir)) {
    @mkdir($outputDir, 0777, true);
}
echo "Crawling {$websiteUrl}...\n";

// Crawl starten
$requestBody = json_encode([
    'url'           => $websiteUrl,
    'limit'         => 100,
    'scrapeOptions' => ['formats' => ['markdown']],
]);

$crawlResponse = httpRequest(
    'POST',
    'https://api.firecrawl.dev/v1/crawl',
    [
        "Authorization: Bearer {$firecrawlApiKey}",
        'Content-Type: application/json',
    ],
    $requestBody
);

$crawlData = json_decode($crawlResponse, true);
$crawlId = $crawlData['id'] ?? '';
if (is_bool($crawlId)) {
    $crawlId = '';
}

if ($crawlId === '') {
    echo "Fehler: Crawl konnte nicht gestartet werden\n";
    printJsonPretty($crawlResponse);
    exit(1);
}

echo "Crawl ID: {$crawlId}\n";

// Status prüfen
while (true) {
    $statusResponse = httpRequest(
        'GET',
        "https://api.firecrawl.dev/v1/crawl/{$crawlId}",
        ["Authorization: Bearer {$firecrawlApiKey}"]
    );

    $statusData = json_decode($statusResponse, true);
    $status = $statusData['status'] ?? 'unknown';
    if (is_bool($status)) {
        $status = 'unknown';
    }
    echo "Status: {$status}\n";

    if ($status === 'completed') {
        file_put_contents(
            $outputDir . '/' . date('Ymd') . '_crawl.json',
            $statusResponse . "\n"
        );
        echo "Gespeichert in {$outputDir}\n";
        break;
    }

    if ($status === 'failed') {
        echo "Crawl fehlgeschlagen\n";
        exit(1);
    }

    sleep(5);
}
