<?php
// abstraction-provenance: {"artifact_sha256": "64f1a58458b6af39f719cfd9daf4dd04bdbdf2137e364d56a2ff20cc1d2b0e6f", "source_sha256": "23879e22856f8bcfb0ddda7c9b1d7b0d7f3af474cea8620c1f7c10511ef03ed5", "target_language": "php"}
// tiktok-common.js — portiert nach php
// Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live/scripts/tiktok-common.js
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py
/**
 * Shared TikTok LIVE safety contract: handle normalization, per-CPU load
 * preflight, exact account LIVE selectors, strict HTTPS TikTok-CDN FLV
 * validation, and normalized extractor statuses.
 */

const DEFAULT_MAX_LOAD_PER_CPU = 1.5;
const USERNAME_PATTERN = '/^[A-Za-z0-9._]{1,24}$/';
const FAILURE_STATUSES = [
    'offline',
    'restricted',
    'overloaded',
    'dependency_missing',
    'technical_error',
];

function jsTruthy($value): bool
{
    if ($value === null || $value === false) {
        return false;
    }
    if (is_int($value) || is_float($value)) {
        return $value != 0 && !is_nan((float) $value);
    }
    if (is_string($value)) {
        return $value !== '';
    }
    return true;
}

function jsString($value): string
{
    if ($value === null) {
        return 'null';
    }
    if ($value === true) {
        return 'true';
    }
    if ($value === false) {
        return 'false';
    }
    if (is_string($value)) {
        return $value;
    }
    if (is_int($value) || is_float($value)) {
        if (is_nan((float) $value)) {
            return 'NaN';
        }
        if (is_infinite((float) $value)) {
            return $value > 0 ? 'Infinity' : '-Infinity';
        }
        return (string) $value;
    }
    if (is_array($value)) {
        return implode(',', array_map(
            static fn($item): string => $item === null ? '' : jsString($item),
            $value
        ));
    }
    return '[object Object]';
}

function jsNumber($value): float
{
    if ($value === null) {
        return 0.0;
    }
    if (is_bool($value)) {
        return $value ? 1.0 : 0.0;
    }
    if (is_int($value) || is_float($value)) {
        return (float) $value;
    }

    $string = trim(jsString($value));
    if ($string === '') {
        return 0.0;
    }
    if (preg_match('/^[+-]?Infinity$/', $string)) {
        return $string[0] === '-' ? -INF : INF;
    }
    if (preg_match('/^0[xX][0-9a-fA-F]+$/', $string)) {
        return (float) hexdec(substr($string, 2));
    }
    if (preg_match('/^0[bB][01]+$/', $string)) {
        return (float) bindec(substr($string, 2));
    }
    if (preg_match('/^0[oO][0-7]+$/', $string)) {
        return (float) octdec(substr($string, 2));
    }
    if (!is_numeric($string)) {
        return NAN;
    }
    return (float) $string;
}

function objectValue($object, string $key, $default = null)
{
    if (is_object($object)) {
        return property_exists($object, $key) ? $object->{$key} : $default;
    }
    if (is_array($object)) {
        return array_key_exists($key, $object) ? $object[$key] : $default;
    }
    return $default;
}

function environmentValue($env, string $key, &$exists)
{
    if (is_array($env)) {
        $exists = array_key_exists($key, $env);
        return $exists ? $env[$key] : null;
    }
    if (is_object($env)) {
        $exists = property_exists($env, $key);
        return $exists ? $env->{$key} : null;
    }
    $value = getenv($key);
    $exists = $value !== false;
    return $exists ? $value : null;
}

function normalizeUsername($raw): string
{
    $username = jsTruthy($raw) ? jsString($raw) : '';
    $username = preg_replace('/^[\s\p{Z}\x{FEFF}]+|[\s\p{Z}\x{FEFF}]+$/u', '', $username);
    $username = preg_replace('/^@+/', '', $username);

    if (!preg_match(USERNAME_PATTERN, $username)) {
        throw new RuntimeException(
            'Invalid TikTok username; expected 1-24 letters, digits, dots, or underscores'
        );
    }

    return $username;
}

function cpuCount(): int
{
    $count = 0;
    $cpuInfo = @file_get_contents('/proc/cpuinfo');
    if ($cpuInfo !== false && preg_match_all('/^processor\s*:/m', $cpuInfo, $matches)) {
        $count = count($matches[0]);
    }

    if ($count < 1) {
        $environmentCount = getenv('NUMBER_OF_PROCESSORS');
        if ($environmentCount !== false && ctype_digit($environmentCount)) {
            $count = (int) $environmentCount;
        }
    }

    return max(1, $count);
}

function loadState($env = null): array
{
    $env = $env ?? null;
    $cpuCount = cpuCount();

    $testLoad = environmentValue($env, 'TIKTOK_TEST_LOAD_PER_CPU', $testLoadExists);
    if ($testLoadExists) {
        $observed = jsNumber($testLoad);
    } else {
        $loadAverage = sys_getloadavg();
        $observed = is_array($loadAverage) && isset($loadAverage[0])
            ? $loadAverage[0] / $cpuCount
            : NAN;
    }

    $maximumValue = environmentValue($env, 'TIKTOK_MAX_LOAD_PER_CPU', $maximumExists);
    $maximum = $maximumExists
        ? jsNumber($maximumValue)
        : DEFAULT_MAX_LOAD_PER_CPU;

    if (!is_finite($observed) || !is_finite($maximum) || $maximum <= 0) {
        throw new RuntimeException('Invalid TikTok load configuration');
    }

    return [
        'overloaded' => $observed > $maximum,
        'loadPerCpu' => $observed,
        'maximum' => $maximum,
    ];
}

function enforceLoadLimit($method): array
{
    $state = loadState();
    if (!$state['overloaded']) {
        return $state;
    }

    $message = [
        'status' => 'overloaded',
        'method' => $method,
        'loadPerCpu' => (float) number_format($state['loadPerCpu'], 3, '.', ''),
        'maximum' => $state['maximum'],
        'message' => 'Host is overloaded; retry on another node or later',
    ];
    fwrite(STDERR, json_encode($message, JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE) . "\n");
    exit(75);
}

function liveHrefSelectors(string $username): array
{
    $href = '/@' . $username . '/live';
    return [
        'a[href="' . $href . '"]',
        'a[href^="' . $href . '?"]',
    ];
}

function parsedUrl($value): ?array
{
    try {
        $url = jsString($value);
        $parts = parse_url($url);
    } catch (Throwable $error) {
        return null;
    }

    if (!is_array($parts) || !isset($parts['scheme'], $parts['host'])) {
        return null;
    }

    $scheme = strtolower($parts['scheme']);
    $host = strtolower($parts['host']);
    if ($scheme === '' || $host === '' || preg_match('/[\s\\\\]/', $host)) {
        return null;
    }

    return [
        'protocol' => $scheme . ':',
        'hostname' => $host,
        'pathname' => $parts['path'] ?? '',
    ];
}

function isAllowedStreamUrl($value): bool
{
    $url = parsedUrl($value);
    if ($url === null) {
        return false;
    }

    return $url['protocol'] === 'https:'
        && strpos(strtolower($url['pathname']), '.flv') !== false
        && preg_match('/(^|\.)tiktokcdn(?:-[a-z0-9-]+)?\.com$/', $url['hostname']) === 1;
}

function isSuccessfulStreamResponse($status, $value): bool
{
    return (is_int($status) || is_float($status))
        && is_finite((float) $status)
        && floor((float) $status) === (float) $status
        && $status >= 200
        && $status < 300
        && isAllowedStreamUrl($value);
}

function qualityKeyFromUrl($value): ?string
{
    $url = parsedUrl($value);
    if ($url === null) {
        return null;
    }

    if (preg_match('/_(uhd_60|hd_60|origin|hd|sd|ld|ao)\.(?:flv|m3u8)/', strtolower($url['pathname']), $matches)) {
        return $matches[1];
    }

    return null;
}

function normalizeExtractorResult($value, $method, $username): array
{
    $technicalError = [
        'success' => false,
        'status' => 'technical_error',
        'method' => $method,
        'username' => $username,
        'message' => 'invalid extractor result',
    ];

    if (!is_object($value) && !is_array($value)) {
        return $technicalError;
    }
    if (is_array($value) && array_is_list($value)) {
        return $technicalError;
    }

    $success = objectValue($value, 'success');
    if ($success === true) {
        if (objectValue($value, 'status') !== 'live' || !isAllowedStreamUrl(objectValue($value, 'url'))) {
            return $technicalError;
        }

        $result = is_object($value) ? get_object_vars($value) : $value;
        $result['success'] = true;
        $result['status'] = 'live';
        return $result;
    }

    if ($success !== false) {
        return $technicalError;
    }

    $result = is_object($value) ? get_object_vars($value) : $value;
    $status = objectValue($value, 'status');
    $result['success'] = false;
    $result['status'] = in_array($status, FAILURE_STATUSES, true)
        ? $status
        : 'technical_error';

    $resultMethod = objectValue($value, 'method');
    $result['method'] = is_string($resultMethod) ? $resultMethod : $method;

    $resultUsername = objectValue($value, 'username');
    $result['username'] = is_string($resultUsername) ? $resultUsername : $username;

    unset($result['url'], $result['streams'], $result['allUrls']);
    return $result;
}

function classifyFinalFailure(array $results): string
{
    $statuses = [];
    foreach ($results as $result) {
        $status = objectValue($result, 'status');
        if (in_array($status, FAILURE_STATUSES, true)) {
            $statuses[$status] = true;
        }
    }

    foreach (['overloaded', 'restricted', 'technical_error', 'offline', 'dependency_missing'] as $status) {
        if (isset($statuses[$status])) {
            return $status;
        }
    }

    return 'technical_error';
}

function exitCodeForResult($result): int
{
    if (objectValue($result, 'success') === true && objectValue($result, 'status') === 'live') {
        return 0;
    }
    if (objectValue($result, 'status') === 'overloaded') {
        return 75;
    }
    if (in_array(objectValue($result, 'status'), ['offline', 'restricted'], true)) {
        return 1;
    }
    return 2;
}

function classifyDirectLiveState(array $input): array
{
    $username = $input['username'] ?? null;
    $currentPath = $input['currentPath'] ?? null;
    $title = $input['title'] ?? null;
    $bodyText = $input['bodyText'] ?? null;
    $successfulStreamResponse = $input['successfulStreamResponse'] ?? null;

    $expectedPath = '/@' . jsString($username) . '/live';
    if ($currentPath !== $expectedPath) {
        return ['status' => 'offline', 'reason' => 'target live page redirected'];
    }
    if (jsTruthy($successfulStreamResponse)) {
        return ['status' => 'live', 'reason' => 'successful TikTok CDN stream response'];
    }

    $body = jsTruthy($bodyText) ? jsString($bodyText) : '';
    $normalizedBody = preg_replace('/\s+/u', ' ', $body);
    $normalizedBody = strtolower($normalizedBody);
    $normalizedTitle = strtolower(jsTruthy($title) ? jsString($title) : '');
    $accountLiveTitle = strpos(
        $normalizedTitle,
        '(@' . strtolower(jsString($username)) . ') is live'
    ) !== false;

    $endedMarkers = [
        'live has ended',
        'das live ist beendet',
        'live wurde beendet',
        'dieses live ist beendet',
        'stream has ended',
    ];

    foreach ($endedMarkers as $marker) {
        if (strpos($normalizedBody, $marker) !== false) {
            return ['status' => 'offline', 'reason' => 'target live page reports ended stream'];
        }
    }

    $restrictionMarkers = [
        'dieses live enthält themen, die von einigen als unangenehm empfunden werden könnten',
        'melde dich an, um das beste aus deiner tiktok-erfahrung herauszuholen',
        'bei tiktok anmelden',
        'melde dich an für das volle live-erlebnis',
        'melde dich an für das vollständige erlebnis',
        'this live may contain content that could be uncomfortable',
        'log in to tiktok',
        'log in for the full live experience',
        'mature content',
        'age-restricted',
        'viewer discretion',
    ];

    if ($accountLiveTitle) {
        foreach ($restrictionMarkers as $marker) {
            if (strpos($normalizedBody, $marker) !== false) {
                return ['status' => 'restricted', 'reason' => 'target live page requires authentication'];
            }
        }

        return [
            'status' => 'restricted',
            'reason' => 'target is live but no accessible media response was available',
        ];
    }

    return ['status' => 'offline', 'reason' => 'no account-specific live signal'];
}

function forcedOffline($method, $username): bool
{
    if (getenv('TIKTOK_TEST_OFFLINE') !== '1') {
        return false;
    }

    $message = [
        'success' => false,
        'status' => 'offline',
        'method' => $method,
        'username' => $username,
        'message' => 'forced offline test mode',
    ];
    fwrite(STDERR, json_encode($message, JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE) . "\n");
    return true;
}
