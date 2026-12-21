<?php
// abstraction-provenance: {"artifact_sha256": "58968a831d9cacae218b436eae23afb80387b1675161df61dda4ee49989ec5f8", "source_sha256": "0fed9a52fe39dad803724e2ee35889a4c7781dcd93492784564d895c974ee47b", "target_language": "php"}
// verify-downloads.py — portiert nach php
// Quelle: python, Projects@TikTok-Live-Companion:site/scripts/verify-downloads.py
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:site/scripts/verify-downloads.py
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py
function readBytes(string $path): string
{
    $data = @file_get_contents($path);
    if ($data === false) {
        throw new RuntimeException('Unable to read file: ' . $path);
    }
    return $data;
}

function prettyJson($value): string
{
    $json = json_encode($value, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES);
    if ($json === false) {
        throw new RuntimeException('Unable to encode JSON: ' . json_last_error_msg());
    }

    return preg_replace_callback('/^( +)/m', static function ($match) {
        return str_repeat(' ', (int) (strlen($match[1]) / 2));
    }, $json);
}

function parseArguments(array $argv): array
{
    $baseUrl = null;
    $report = null;

    for ($i = 1, $count = count($argv); $i < $count; $i++) {
        $argument = $argv[$i];

        if ($argument === '--help' || $argument === '-h') {
            echo "usage: verify-downloads.php --base-url BASE_URL --report REPORT\n";
            exit(0);
        }

        if (strncmp($argument, '--base-url=', 11) === 0) {
            $baseUrl = substr($argument, 11);
        } elseif ($argument === '--base-url') {
            if (!isset($argv[$i + 1])) {
                throw new InvalidArgumentException('argument --base-url: expected one argument');
            }
            $baseUrl = $argv[++$i];
        } elseif (strncmp($argument, '--report=', 9) === 0) {
            $report = substr($argument, 9);
        } elseif ($argument === '--report') {
            if (!isset($argv[$i + 1])) {
                throw new InvalidArgumentException('argument --report: expected one argument');
            }
            $report = $argv[++$i];
        } else {
            throw new InvalidArgumentException('unrecognized argument: ' . $argument);
        }
    }

    if ($baseUrl === null) {
        throw new InvalidArgumentException('the following arguments are required: --base-url');
    }
    if ($report === null) {
        throw new InvalidArgumentException('the following arguments are required: --report');
    }

    return [$baseUrl, $report];
}

[$baseUrl, $reportPath] = parseArguments($argv);

$root = dirname(__FILE__, 2);
$checksumPath = $root . '/public/downloads/tiktok-live-companion-0.8.2-SHA256.txt';
$checksumText = readBytes($checksumPath);
$results = [];

foreach (preg_split('/\r\n|\n|\r/', $checksumText) as $line) {
    if ($line === '' && $checksumText !== '' && substr($checksumText, -1) === "\n") {
        continue;
    }

    $separator = strpos($line, '  ');
    if ($separator === false) {
        throw new RuntimeException('Invalid checksum line: ' . $line);
    }

    $expected = substr($line, 0, $separator);
    $name = substr($line, $separator + 2);
    $url = rtrim($baseUrl, '/') . '/downloads/' . $name;

    $context = stream_context_create([
        'http' => [
            'timeout' => 30,
        ],
    ]);
    $data = @file_get_contents($url, false, $context);
    if ($data === false) {
        throw new RuntimeException('Unable to download: ' . $url);
    }

    $actual = hash('sha256', $data);
    if ($actual !== $expected || $data !== readBytes($root . '/public/downloads/' . $name)) {
        throw new RuntimeException('HTTP artifact mismatch: ' . $name);
    }

    $temporaryFile = tempnam(sys_get_temp_dir(), 'verify-downloads-');
    if ($temporaryFile === false) {
        throw new RuntimeException('Unable to create temporary file');
    }

    try {
        if (file_put_contents($temporaryFile, $data) === false) {
            throw new RuntimeException('Unable to write temporary archive');
        }

        $archive = new ZipArchive();
        $opened = $archive->open($temporaryFile);
        if ($opened !== true) {
            throw new RuntimeException('Corrupt archive: ' . $name);
        }

        try {
            for ($index = 0; $index < $archive->numFiles; $index++) {
                $entryData = $archive->getFromIndex($index);
                $entryStat = $archive->statIndex($index);

                if ($entryData === false || $entryStat === false) {
                    throw new RuntimeException('Corrupt archive: ' . $name);
                }

                $actualCrc = sprintf('%08x', crc32($entryData));
                $expectedCrc = sprintf('%08x', (int) $entryStat['crc']);
                if ($actualCrc !== $expectedCrc) {
                    throw new RuntimeException('Corrupt archive: ' . $name);
                }
            }

            if (strpos($name, '-extension-') !== false) {
                $manifestData = $archive->getFromName('manifest.json');
                if ($manifestData === false) {
                    throw new RuntimeException('Unable to read manifest.json');
                }

                $manifest = json_decode($manifestData, true);
                if (!is_array($manifest) || !isset($manifest['version']) || $manifest['version'] !== '0.8.2') {
                    throw new RuntimeException('Wrong extension version');
                }

                foreach (['background.js', 'content.js', 'sidepanel.js', 'sidepanel.html'] as $source) {
                    $archiveSource = $archive->getFromName($source);
                    if ($archiveSource === false || $archiveSource !== readBytes(dirname($root) . '/plugin-source/browser-extension/' . $source)) {
                        throw new RuntimeException('Extension source mismatch: ' . $source);
                    }
                }
            }
        } finally {
            $archive->close();
        }
    } finally {
        @unlink($temporaryFile);
    }

    $results[] = [
        'name' => $name,
        'sha256' => $actual,
        'bytes' => strlen($data),
        'verified' => true,
    ];
}

$reportJson = prettyJson([
    'base_url' => $baseUrl,
    'artifacts' => $results,
]);

if (file_put_contents($reportPath, $reportJson) === false) {
    throw new RuntimeException('Unable to write report: ' . $reportPath);
}

echo prettyJson($results) . PHP_EOL;
