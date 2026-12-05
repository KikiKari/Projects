<?php
// abstraction-provenance: {"artifact_sha256": "4e8d79a6a357a3fcef88c0f3f290032fc117ca4a40aecd52fc940c6c3f418037", "source_sha256": "1c74aa0ec785639584af8f4d4e128e120c85d9712a7fca7650c80bfc0c1fe946", "target_language": "php"}
// tiktok-get-stream.js — portiert nach php
// Quelle: javascript, OpenClaw@gateway1:skills/tiktok-live/scripts/tiktok-get-stream.js
// Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py
/**
 * TikTok Stream URL Extractor
 * Führt zuerst den profilgebundenen Status-Checker aus.
 * Nur bei bestätigtem Live-Status werden FLV-Netzwerk-URLs erfasst.
 * Offline wird keine Stream-URL ausgegeben.
 */

$rawUsername = $argv[1] ?? null;
if (!$rawUsername) {
    fwrite(STDERR, 'Usage: php tiktok-get-stream.php <username>' . PHP_EOL);
    exit(1);
}
$username = ltrim($rawUsername, '@');
if (!$username) {
    fwrite(STDERR, 'Username must not be empty' . PHP_EOL);
    exit(1);
}

function rejectBusyNode(): void {
    $limit = getenv('TIKTOK_MAX_LOAD_PER_CPU');
    if ($limit === false || !is_numeric($limit) || (float)$limit <= 0) {
        return;
    }

    $load = sys_getloadavg();
    $cpuCount = max(1, (int)shell_exec('nproc 2>/dev/null || echo 1'));
    $normalizedLoad = $load[0] / $cpuCount;
    if ($normalizedLoad > (float)$limit) {
        fwrite(STDERR, sprintf('NODE_BUSY normalizedLoad=%.2f limit=%s' . PHP_EOL, $normalizedLoad, $limit));
        exit(75);
    }
}

rejectBusyNode();

function verifyLiveStatus(string $username): bool {
    $checkerPath = __DIR__ . '/tiktok-check-profile.php';
    if (!file_exists($checkerPath)) {
        fwrite(STDERR, 'Checker script not found: ' . $checkerPath . PHP_EOL);
        return false;
    }

    $descriptorSpec = [
        0 => ['pipe', 'r'],
        1 => ['pipe', 'w'],
        2 => ['pipe', 'w'],
    ];

    $process = proc_open(
        'php ' . escapeshellarg($checkerPath) . ' ' . escapeshellarg($username),
        $descriptorSpec,
        $pipes,
        __DIR__,
        $_ENV
    );

    if (!is_resource($process)) {
        return false;
    }

    fclose($pipes[0]);

    $stdout = stream_get_contents($pipes[1]);
    fclose($pipes[1]);

    $stderr = stream_get_contents($pipes[2]);
    fclose($pipes[2]);

    $exitCode = proc_close($process);

    if ($exitCode === 0) {
        $result = json_decode($stdout, true);
        if (is_array($result) && isset($result['isLive']) && $result['isLive'] === true) {
            return true;
        }
    }

    // Fallback: try to parse JSON from stderr if stdout failed
    if ($stderr) {
        try {
            $result = json_decode($stderr, true);
            if (is_array($result) && isset($result['isLive']) && $result['isLive'] === true) {
                return true;
            }
        } catch (Exception $e) {
            // kein verwertbares JSON
        }
    }

    return false;
}

function getStreamUrl(string $username): bool {
    if (!verifyLiveStatus($username)) {
        $output = json_encode([
            'username' => $username,
            'isLive' => false,
            'error' => 'User is not currently live.',
            'timestamp' => date('c'),
        ], JSON_PRETTY_PRINT);
        fwrite(STDERR, $output . PHP_EOL);
        return false;
    }

    // Simulate browser behavior using Playwright via CLI (since PHP has no native browser automation)
    // We'll use a PHP wrapper for Playwright if available, otherwise fall back to a simple cURL-based approach
    // Since PHP has no built-in browser automation, we simulate the behavior with a subprocess call to a Node.js script
    // that uses Playwright (as the original JS script does), then parse its output.

    $scriptPath = __DIR__ . '/tiktok-get-stream-playwright.php';
    if (!file_exists($scriptPath)) {
        // Fallback: create a temporary Node.js script to run the original JS logic
        $jsScript = __DIR__ . '/tiktok-get-stream.js';
        if (!file_exists($jsScript)) {
            fwrite(STDERR, 'No Playwright implementation found. Cannot extract stream URL.' . PHP_EOL);
            return false;
        }

        $descriptorSpec = [
            0 => ['pipe', 'r'],
            1 => ['pipe', 'w'],
            2 => ['pipe', 'w'],
        ];

        $process = proc_open(
            'node ' . escapeshellarg($jsScript) . ' ' . escapeshellarg($username),
            $descriptorSpec,
            $pipes,
            __DIR__,
            $_ENV
        );

        if (!is_resource($process)) {
            fwrite(STDERR, 'Failed to launch Node.js process.' . PHP_EOL);
            return false;
        }

        fclose($pipes[0]);

        $stdout = stream_get_contents($pipes[1]);
        fclose($pipes[1]);

        $stderr = stream_get_contents($pipes[2]);
        fclose($pipes[2]);

        $exitCode = proc_close($process);

        if ($exitCode === 0) {
            $result = json_decode($stdout, true);
            if (is_array($result) && isset($result['isLive']) && $result['isLive'] === true) {
                echo $stdout;
                return true;
            }
        }

        fwrite(STDERR, $stderr ?: $stdout);
        return false;
    }

    // If tiktok-get-stream-playwright.php exists, use it (assumed to be implemented in PHP with Playwright via CLI)
    $descriptorSpec = [
        0 => ['pipe', 'r'],
        1 => ['pipe', 'w'],
        2 => ['pipe', 'w'],
    ];

    $process = proc_open(
        'php ' . escapeshellarg($scriptPath) . ' ' . escapeshellarg($username),
        $descriptorSpec,
        $pipes,
        __DIR__,
        $_ENV
    );

    if (!is_resource($process)) {
        fwrite(STDERR, 'Failed to launch PHP Playwright wrapper.' . PHP_EOL);
        return false;
    }

    fclose($pipes[0]);

    $stdout = stream_get_contents($pipes[1]);
    fclose($pipes[1]);

    $stderr = stream_get_contents($pipes[2]);
    fclose($pipes[2]);

    $exitCode = proc_close($process);

    if ($exitCode === 0) {
        echo $stdout;
        return true;
    }

    fwrite(STDERR, $stderr);
    return false;
}

$success = getStreamUrl($username);
exit($success ? 0 : 1);
