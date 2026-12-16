<?php
// abstraction-provenance: {"artifact_sha256": "8ecda49f24e25247e073a59a079728adf23af2514f0826feac53b32aa4821100", "source_sha256": "296d7bf0d3cace886989f316ec627d932e5f8a2dff0be67e37a7b700ce6a1637", "target_language": "php"}
// websearch-monitor.sh — portiert nach php
// Quelle: shell, OpenClaw@gateway1:scripts/websearch-monitor.sh
// auch in: OpenClaw@gateway2:scripts/websearch-monitor.sh
// Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py
// Web Search Script: Server-Monitoring mit Tavily
// Verwendung: php websearch-monitor.php [TOPIC]

/**
 * Prüft, ob ein externes Kommando im PATH verfügbar ist
 * (entspricht `command -v` in der Shell).
 */
function commandExists(string $command): bool
{
    if (strpos($command, DIRECTORY_SEPARATOR) !== false) {
        return is_executable($command);
    }

    $path = getenv('PATH');
    if ($path === false || $path === '') {
        return false;
    }

    foreach (explode(PATH_SEPARATOR, $path) as $dir) {
        if ($dir === '') {
            continue;
        }
        $candidate = rtrim($dir, DIRECTORY_SEPARATOR) . DIRECTORY_SEPARATOR . $command;
        if (is_executable($candidate)) {
            return true;
        }
    }

    return false;
}

/**
 * Führt ein externes Kommando aus, unterdrückt dessen stderr
 * (entspricht `2>/dev/null`) und liefert stdout zurück.
 */
function runCommand(string $command): string
{
    $process = proc_open(
        $command,
        [
            0 => ['pipe', 'r'],
            1 => ['pipe', 'w'],
            2 => ['file', '/dev/null', 'w'],
        ],
        $pipes
    );

    if (!is_resource($process)) {
        return '';
    }

    fclose($pipes[0]);

    $output = stream_get_contents($pipes[1]);
    fclose($pipes[1]);

    proc_close($process);

    return $output === false ? '' : $output;
}

/**
 * Führt einen HTTP-GET-Request aus und liefert den Antwortkörper zurück
 * (entspricht `curl -s ...`), oder false bei Fehler.
 */
function httpGet(string $url)
{
    $context = stream_context_create([
        'http' => [
            'method'        => 'GET',
            'ignore_errors' => true,
            'timeout'       => 10,
        ],
    ]);

    $level = error_reporting(0);
    $body  = @file_get_contents($url, false, $context);
    error_reporting($level);

    return $body;
}

$topic = $argv[1] ?? 'Linux kernel security updates';

// Security-News prüfen
echo 'Prüfe: ' . $topic . PHP_EOL;

// Versuche zuerst Tavily CLI
if (commandExists('tvly')) {
    $command = 'tvly search ' . escapeshellarg($topic)
        . ' --topic news --time-range week --max-results 5 --include-answer advanced';

    $data = json_decode(runCommand($command), true);

    // jq -r '.answer // "Keine Zusammenfassung verfügbar"'
    $answer = is_array($data) ? ($data['answer'] ?? null) : null;

    if ($answer === null || $answer === false) {
        echo 'Keine Zusammenfassung verfügbar' . PHP_EOL;
    } elseif (is_string($answer)) {
        echo $answer . PHP_EOL;
    } else {
        echo json_encode($answer) . PHP_EOL;
    }
} else {
    // Fallback zu einfacher Web-Suche (SearXNG)
    $url = 'http://localhost:8888/search?' . http_build_query([
        'q'      => $topic,
        'format' => 'json',
    ]);

    $body = httpGet($url);

    if ($body === false) {
        echo 'SearXNG nicht verfügbar' . PHP_EOL;
    } else {
        $data = json_decode($body, true);

        // jq -r '.results[:3] | .[] | "\(.title)\n\(.url)"'
        if (!is_array($data) || !is_array($data['results'] ?? null)) {
            echo 'SearXNG nicht verfügbar' . PHP_EOL;
        } else {
            foreach (array_slice($data['results'], 0, 3) as $result) {
                echo ($result['title'] ?? '') . PHP_EOL;
                echo ($result['url'] ?? '') . PHP_EOL;
            }
        }
    }
}
