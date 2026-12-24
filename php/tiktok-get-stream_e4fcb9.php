<?php
// abstraction-provenance: {"artifact_sha256": "6ddc9cc67eefacf1909859bdf5f9910b4288cdb7f9fe6fdec0aaf80bad7b074f", "source_sha256": "e4fcb95b6aa05b8fa419b7ed085317debab4e29b8cfb62a4d3ab8ec952610874", "target_language": "php"}
// tiktok-get-stream.js — portiert nach php
// Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/tiktok-get-stream.js
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py
require_once __DIR__ . '/tiktok-common.php';

const FALLBACK_TIMEOUT_MS = 45000;
const FALLBACK_MAX_OUTPUT = 1048576;

function logMessage(string $message): void
{
    fwrite(STDERR, $message . PHP_EOL);
}

function runFallback(string $scriptPath, array $args): array
{
    $command = array_merge(['setsid', 'bash', $scriptPath], $args);
    $descriptors = [
        0 => ['file', '/dev/null', 'r'],
        1 => ['pipe', 'w'],
        2 => ['pipe', 'w'],
    ];

    try {
        $process = proc_open($command, $descriptors, $pipes, __DIR__);
    } catch (Throwable $error) {
        return [
            'code' => 2,
            'stdout' => '',
            'stderr' => $error->getMessage(),
        ];
    }

    if (!is_resource($process)) {
        return [
            'code' => 2,
            'stdout' => '',
            'stderr' => 'could not start fallback process',
        ];
    }

    stream_set_blocking($pipes[1], false);
    stream_set_blocking($pipes[2], false);

    $stdout = '';
    $stderr = '';
    $overflow = false;
    $timedOut = false;
    $start = microtime(true);
    $termTime = null;

    while (true) {
        $read = [];
        if (!feof($pipes[1])) {
            $read[] = $pipes[1];
        }
        if (!feof($pipes[2])) {
            $read[] = $pipes[2];
        }

        if ($read !== []) {
            $write = null;
            $except = null;
            @stream_select($read, $write, $except, 0, 100000);

            foreach ($read as $stream) {
                $chunk = stream_get_contents($stream);
                if ($chunk === false || $chunk === '') {
                    continue;
                }

                if ($stream === $pipes[1]) {
                    if (strlen($stdout) + strlen($chunk) > FALLBACK_MAX_OUTPUT) {
                        $overflow = true;
                    } else {
                        $stdout .= $chunk;
                    }
                } else {
                    if (strlen($stderr) + strlen($chunk) > FALLBACK_MAX_OUTPUT) {
                        $overflow = true;
                    } else {
                        $stderr .= $chunk;
                    }
                }
            }
        } else {
            usleep(100000);
        }

        $status = proc_get_status($process);
        if (!$status['running']) {
            // Drain any output still buffered after the process exits.
            foreach ([1, 2] as $index) {
                $chunk = stream_get_contents($pipes[$index]);
                if ($chunk === false || $chunk === '') {
                    continue;
                }

                if ($index === 1) {
                    if (strlen($stdout) + strlen($chunk) > FALLBACK_MAX_OUTPUT) {
                        $overflow = true;
                    } else {
                        $stdout .= $chunk;
                    }
                } else {
                    if (strlen($stderr) + strlen($chunk) > FALLBACK_MAX_OUTPUT) {
                        $overflow = true;
                    } else {
                        $stderr .= $chunk;
                    }
                }
            }
            break;
        }

        if (!$timedOut && (microtime(true) - $start) * 1000 >= FALLBACK_TIMEOUT_MS) {
            $timedOut = true;
            $termTime = microtime(true);

            if (function_exists('posix_kill') && !empty($status['pid'])) {
                @posix_kill(-$status['pid'], SIGTERM);
            } else {
                @proc_terminate($process, SIGTERM);
            }
        } elseif ($timedOut && $termTime !== null && microtime(true) - $termTime >= 3) {
            if (function_exists('posix_kill') && !empty($status['pid'])) {
                @posix_kill(-$status['pid'], SIGKILL);
            } else {
                @proc_terminate($process, SIGKILL);
            }
            $termTime = null;
        }
    }

    foreach ([1, 2] as $index) {
        if (isset($pipes[$index]) && is_resource($pipes[$index])) {
            fclose($pipes[$index]);
        }
    }

    $closeCode = proc_close($process);
    $code = $status['exitcode'] >= 0 ? $status['exitcode'] : $closeCode;

    if ($overflow) {
        return [
            'code' => 2,
            'stdout' => '',
            'stderr' => 'fallback output exceeded limit',
        ];
    }

    if ($timedOut) {
        return [
            'code' => 2,
            'stdout' => $stdout,
            'stderr' => trim($stderr . "\nfallback timeout"),
        ];
    }

    return [
        'code' => $code >= 0 ? $code : 2,
        'stdout' => trim($stdout),
        'stderr' => trim($stderr),
    ];
}

function parseFallbackResult(string $method, string $username, array $execution): array
{
    foreach ([$execution['stdout'], $execution['stderr']] as $text) {
        if ($text === '') {
            continue;
        }

        $value = json_decode($text);
        if (json_last_error() === JSON_ERROR_NONE && is_object($value)) {
            return normalizeExtractorResult($value, $method, $username);
        }
    }

    return normalizeExtractorResult(
        [
            'success' => false,
            'status' => $execution['code'] === 75 ? 'overloaded' : 'technical_error',
            'method' => $method,
            'username' => $username,
            'message' => $execution['stderr'] !== ''
                ? $execution['stderr']
                : "fallback exited {$execution['code']}",
        ],
        $method,
        $username
    );
}

function playwrightPreflight(): array
{
    return [
        'ok' => false,
        'status' => 'dependency_missing',
        'error' => 'Playwright Chromium unavailable: no PHP Playwright integration is installed',
    ];
}

function extractWithPlaywright(string $username, string $qualityPreference): array
{
    $preflight = playwrightPreflight();

    return [
        'success' => false,
        'method' => 'playwright',
        'status' => $preflight['status'],
        'error' => $preflight['error'],
    ];
}

function tryStreamlink(string $username, string $quality): array
{
    $scriptPath = __DIR__ . '/extraction-methods/extract-tiktok-streamlink.sh';
    $execution = runFallback($scriptPath, [$username, $quality, '--json']);

    return parseFallbackResult('streamlink', $username, $execution);
}

function tryYtDlp(string $username, string $quality): array
{
    $scriptPath = __DIR__ . '/extraction-methods/extract-tiktok-yt-dlp.sh';

    $formats = [
        'original' => 'hls-origin/hls-pull/hls-uhd_60/hls-hd_60/hls-hd/hls-sd/hls-ld/flv-origin/flv-hd/flv-ld',
        '1080p60' => 'hls-uhd_60/hls-hd_60/hls-hd/hls-sd/hls-ld/flv-hd/flv-ld',
        '720p60' => 'hls-hd_60/hls-hd/hls-sd/hls-ld/flv-hd/flv-ld',
        '720p' => 'hls-hd/hls-sd/hls-ld/flv-hd/flv-sd/flv-ld',
        '540p' => 'hls-sd/hls-ld/flv-sd/flv-ld',
        '360p' => 'hls-ld/flv-ld',
        'auto' => 'hls-origin/hls-hd/hls-sd/hls-ld/hls-pull/flv-origin/flv-hd/flv-ld',
    ];

    $execution = runFallback($scriptPath, [$username, $formats[$quality], '--json']);

    return parseFallbackResult('yt-dlp', $username, $execution);
}

function getStreamUrl(string $username, string $qualityPreference = 'auto'): array
{
    $timestamp = gmdate('Y-m-d\TH:i:s.v\Z');

    logMessage("[1/3] Trying Playwright for @{$username}...");
    $pwResult = extractWithPlaywright($username, $qualityPreference);

    if (!empty($pwResult['success'])) {
        $pwResult['timestamp'] = $timestamp;
        return $pwResult;
    }
    if (in_array($pwResult['status'] ?? null, ['restricted', 'overloaded'], true)) {
        return $pwResult;
    }
    logMessage('Playwright result: ' . ($pwResult['reason'] ?? $pwResult['error'] ?? 'failed'));

    logMessage("[2/3] Trying streamlink for @{$username} (quality: {$qualityPreference})...");
    $slResult = tryStreamlink($username, $qualityPreference);

    if (!empty($slResult['success'])) {
        return $slResult;
    }
    if (in_array($slResult['status'] ?? null, ['restricted', 'overloaded'], true)) {
        return $slResult;
    }
    logMessage('Streamlink result: ' . ($slResult['message'] ?? $slResult['error'] ?? 'failed'));

    logMessage("[3/3] Trying yt-dlp for @{$username}...");
    $ytResult = tryYtDlp($username, $qualityPreference);

    if (!empty($ytResult['success'])) {
        return $ytResult;
    }
    if (in_array($ytResult['status'] ?? null, ['restricted', 'overloaded'], true)) {
        return $ytResult;
    }
    logMessage('yt-dlp result: ' . ($ytResult['message'] ?? $ytResult['error'] ?? 'failed'));

    $result = [
        'success' => false,
        'status' => classifyFinalFailure([$pwResult, $slResult, $ytResult]),
        'username' => $username,
        'message' => 'All extraction methods failed (Playwright, streamlink, yt-dlp).',
        'timestamp' => $timestamp,
    ];

    $playwrightReason = $pwResult['reason'] ?? $pwResult['error'] ?? null;
    $streamlinkReason = $slResult['message'] ?? $slResult['error'] ?? null;
    $ytdlpReason = $ytResult['message'] ?? $ytResult['error'] ?? null;

    if ($playwrightReason) {
        $result['playwrightReason'] = $playwrightReason;
    }
    if ($streamlinkReason) {
        $result['streamlinkReason'] = $streamlinkReason;
    }
    if ($ytdlpReason) {
        $result['ytdlpReason'] = $ytdlpReason;
    }

    return $result;
}

if ($argc < 2) {
    fwrite(
        STDERR,
        'Usage: php tiktok-get-stream.php <username> [quality: original|1080p60|720p60|720p|540p|360p|auto] [--json]'
        . PHP_EOL
    );
    exit(1);
}

try {
    $cliUsername = normalizeUsername($argv[1]);
} catch (Throwable $error) {
    fwrite(STDERR, $error->getMessage() . PHP_EOL);
    exit(64);
}

enforceLoadLimit('playwright_streamlink_ytdlp');

if (forcedOffline('playwright_streamlink_ytdlp', $cliUsername)) {
    exit(1);
}

$arguments = array_slice($argv, 2);
$cliQuality = 'auto';

foreach ($arguments as $argument) {
    if (!str_starts_with($argument, '--')) {
        $cliQuality = $argument;
        break;
    }
}

$cliJson = in_array('--json', $arguments, true);
$validQualities = ['original', '1080p60', '720p60', '720p', '540p', '360p', 'auto'];

if (!in_array($cliQuality, $validQualities, true)) {
    fwrite(STDERR, 'Invalid quality; expected original, 1080p60, 720p60, 720p, 540p, 360p, or auto' . PHP_EOL);
    exit(64);
}

try {
    $result = getStreamUrl($cliUsername, $cliQuality);

    if ($cliJson) {
        echo json_encode($result, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE) . PHP_EOL;
    } elseif (!empty($result['success'])) {
        echo ($result['url'] ?? '') . PHP_EOL;
    } else {
        fwrite(STDERR, ($result['message'] ?? '') . PHP_EOL);
    }

    exit(exitCodeForResult($result));
} catch (Throwable $error) {
    fwrite(STDERR, 'Unhandled error: ' . $error->getMessage() . PHP_EOL);
    exit(2);
}
