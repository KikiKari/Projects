<?php
// abstraction-provenance: {"artifact_sha256": "54cf5470cdc7ba73635034da20d24018259b27d17d531c10dd12786feb289347", "source_sha256": "4557114fc136c3240a55751a5790e051212e1e8b1c6e659b65b474a2cc2aff14", "target_language": "php"}
// update_readme_stats.py — portiert nach php
// Quelle: python, OpenClaw@main:scripts/update_readme_stats.py
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py
const API_BASE = 'https://clawhub.ai/api/v1';

$token = getenv('CLAWHUB_TOKEN');
if ($token === false) {
    $token = '';
}

$skills = [
    ['Cluster Gateway', 'cluster-gateway'],
    ['MCP Tool Utils', 'mcp-tool-utils'],
    ['Reports Creator', 'reports-creator'],
    ['Relay Node', 'relay-node'],
    ['JSON Utils', 'json-utils'],
    ['Log Collector', 'log-collector'],
    ['TikTok Live Monitor', 'tiktok-live-monitor'],
    ['Doc Scraper', 'doc-scraper'],
    ['Workspace Database Manager', 'workspace-database-manager'],
    ['Scripting Utils', 'scripting-utils'],
];

function getField($value, string $key, $default)
{
    if (!$value instanceof stdClass) {
        throw new TypeError('Expected an object');
    }

    return property_exists($value, $key) ? $value->$key : $default;
}

function pythonTruthy($value): bool
{
    if ($value === null || $value === false || $value === 0 || $value === 0.0 || $value === '') {
        return false;
    }

    if (is_array($value) && count($value) === 0) {
        return false;
    }

    if ($value instanceof stdClass && count(get_object_vars($value)) === 0) {
        return false;
    }

    return true;
}

function fetchSkill(string $slug, string $token)
{
    $headers = "Accept: application/json\r\n";
    if ($token !== '') {
        $headers .= "Authorization: Bearer {$token}\r\n";
    }

    $context = stream_context_create([
        'http' => [
            'method' => 'GET',
            'header' => $headers,
            'timeout' => 10,
        ],
    ]);

    $url = API_BASE . '/skills/' . $slug;
    $response = @file_get_contents($url, false, $context);
    if ($response === false) {
        $error = error_get_last();
        throw new RuntimeException($error['message'] ?? "Failed to fetch {$url}");
    }

    return json_decode($response, false, 512, JSON_THROW_ON_ERROR);
}

function parseSkill($data): array
{
    $skill = getField($data, 'skill', new stdClass());
    $stats = getField($skill, 'stats', new stdClass());

    $latestVersion = getField($data, 'latestVersion', new stdClass());
    $version = getField($latestVersion, 'version', '1.0.0');
    $moderation = getField($data, 'moderation', null);

    $downloads = getField($stats, 'downloads', 0);

    if ($moderation === null) {
        $security = '✅ Pass';
    } elseif (pythonTruthy(getField($moderation, 'isMalwareBlocked', null))) {
        $security = '🚫 Blocked';
    } else {
        $security = '🔍 Review';
    }

    if (!is_string($version)) {
        throw new TypeError('Version must be a string');
    }

    return [
        'downloads' => $downloads,
        'version' => str_starts_with($version, 'v') ? $version : 'v' . $version,
        'security' => $security,
    ];
}

function main(array $skills, string $token): void
{
    $stats = [];
    $errors = 0;

    foreach ($skills as [$name, $slug]) {
        try {
            $data = fetchSkill($slug, $token);
            $skillStats = parseSkill($data);
            $stats[$slug] = $skillStats;

            echo "  OK  {$slug}: {$skillStats['downloads']} downloads, {$skillStats['version']}, {$skillStats['security']}\n";
        } catch (Throwable $exception) {
            fwrite(STDERR, "  ERR {$slug}: {$exception->getMessage()}\n");
            $errors++;
        }
    }

    if (count($stats) === 0) {
        fwrite(STDERR, "No data fetched — aborting.\n");
        exit(1);
    }

    $content = @file_get_contents('README.md');
    if ($content === false) {
        $error = error_get_last();
        throw new RuntimeException($error['message'] ?? 'Unable to read README.md');
    }

    foreach ($skills as [$name, $slug]) {
        if (!array_key_exists($slug, $stats)) {
            continue;
        }

        $downloads = $stats[$slug]['downloads'];
        $pattern = '~(\|\s*\[?' . preg_quote($name, '~') . '\]?[^|]*\|[^|]*\|)\s*\d+\s*(\|)~iu';

        $newContent = preg_replace_callback(
            $pattern,
            static fn(array $matches): string => $matches[1] . ' ' . $downloads . ' ' . $matches[2],
            $content
        );

        if ($newContent !== null && $newContent !== $content) {
            $content = $newContent;
            echo "  Updated: {$name} -> {$downloads}\n";
        }
    }

    if (@file_put_contents('README.md', $content) === false) {
        $error = error_get_last();
        throw new RuntimeException($error['message'] ?? 'Unable to write README.md');
    }

    echo 'Done: ' . count($stats) . " skills, {$errors} errors.\n";
}

main($skills, $token);
