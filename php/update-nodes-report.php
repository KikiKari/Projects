<?php
// abstraction-provenance: {"artifact_sha256": "26f3a6fad31b284ff5f7cc392b7277912723d0203117606da006615858cd6ae5", "source_sha256": "cb7e96de4df6c3d99fc312df6c72552241d20087b9d97b885f58f93f9973f873", "target_language": "php"}
// update-nodes-report.js — portiert nach php
// Quelle: javascript, OpenClaw@gateway1:scripts/update-nodes-report.js
// auch in: OpenClaw@gateway2:scripts/update-nodes-report.js
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py
const DASHBOARD_PATH = __DIR__ . '/../dashboards/nodes-overview.md';

const COLOR_GREEN = "\033[32m";
const COLOR_YELLOW = "\033[33m";
const COLOR_RED = "\033[31m";
const COLOR_BLUE = "\033[34m";
const COLOR_RESET = "\033[0m";

function formatGermanDateTime(DateTimeInterface $dateTime, string $timeZone): string
{
    if (class_exists(IntlDateFormatter::class)) {
        $formatter = new IntlDateFormatter(
            'de_DE',
            IntlDateFormatter::NONE,
            IntlDateFormatter::NONE,
            $timeZone,
            IntlDateFormatter::GREGORIAN,
            'dd.MM.y, HH:mm:ss'
        );

        return $formatter->format($dateTime) ?: '';
    }

    $date = DateTimeImmutable::createFromInterface($dateTime)->setTimezone(new DateTimeZone($timeZone));
    return $date->format('d.m.Y, H:i:s');
}

function getNodeStatus(): array
{
    try {
        $process = proc_open(
            ['openclaw', 'nodes', 'status', '--json'],
            [
                0 => ['pipe', 'r'],
                1 => ['pipe', 'w'],
                2 => ['pipe', 'w'],
            ],
            $pipes
        );

        if (!is_resource($process)) {
            throw new RuntimeException('Unable to start openclaw command');
        }

        fclose($pipes[0]);
        $output = stream_get_contents($pipes[1]);
        $errorOutput = stream_get_contents($pipes[2]);
        fclose($pipes[1]);
        fclose($pipes[2]);

        $exitCode = proc_close($process);
        if ($exitCode !== 0) {
            throw new RuntimeException(trim($errorOutput) !== '' ? trim($errorOutput) : "Command failed with exit code {$exitCode}");
        }

        $nodes = json_decode($output, false, 512, JSON_THROW_ON_ERROR);
        return is_array($nodes) ? $nodes : [];
    } catch (Throwable $error) {
        fwrite(STDERR, COLOR_RED . '❌ Fehler beim Abrufen des Node-Status:' . COLOR_RESET . ' ' . $error->getMessage() . PHP_EOL);
        return [];
    }
}

function updateDashboard(array $nodes): void
{
    $now = formatGermanDateTime(new DateTimeImmutable('now', new DateTimeZone('Europe/Berlin')), 'Europe/Berlin');

    // Manuelle Ergänzung statischer Konfigurationen (da nicht alle Infos über CLI)
    $nodeConfig = [
        '1' => ['name' => 'Gateway',       'os' => 'Ubuntu 22.04', 'ip' => '152.53.145.65', 'wg' => '10.10.0.1', 'tunnel' => '–',          'mode' => 'Gateway'],
        '2' => ['name' => 'Netcup Server', 'os' => 'Ubuntu 22.04', 'ip' => '78.46.123.10',  'wg' => '10.10.0.2', 'tunnel' => '–',          'mode' => 'Node'],
        '3' => ['name' => 'xNetX VPS',     'os' => 'Debian 11',    'ip' => '5.45.105.20',   'wg' => '–',        'tunnel' => 'Port 18794', 'mode' => 'Node'],
        '4' => ['name' => 'Webhosting',    'os' => 'Shared Linux', 'ip' => '–',              'wg' => '–',        'tunnel' => '–',          'mode' => '–'],
        '5' => ['name' => 'Redmi Note 11', 'os' => 'Android',      'ip' => '–',              'wg' => '10.10.0.5', 'tunnel' => '–',          'mode' => 'Node'],
        '6' => ['name' => 'Lenovo (Win)',  'os' => 'Windows 11',   'ip' => '–',              'wg' => '–',        'tunnel' => '–',          'mode' => 'Node'],
    ];

    $rows = [];
    foreach ($nodeConfig as $nodeId => $config) {
        $node = null;
        $namePrefix = explode(' ', $config['name'])[0];

        foreach ($nodes as $candidate) {
            if (!is_object($candidate)) {
                continue;
            }

            $idMatches = isset($candidate->nodeId) && $candidate->nodeId === $nodeId;
            $nameMatches = isset($candidate->name)
                && is_string($candidate->name)
                && str_contains($candidate->name, $namePrefix);

            if ($idMatches || $nameMatches) {
                $node = $candidate;
                break;
            }
        }

        $statusVpn = $node !== null
            ? (($node->status ?? null) === 'paired' ? '✅' : '🔴')
            : '⚠️';
        $statusSsh = $config['tunnel'] !== '–' ? '✅' : '❌';
        $sshKey = in_array($nodeId, ['2', '3'], true)
            ? '❌ (Pending)'
            : ($nodeId === '1' ? 'Local (id_ed25519)' : '❌');

        $lastCheck = '–';
        if ($node !== null) {
            if (isset($node->lastSeen) && is_numeric($node->lastSeen)) {
                try {
                    $seconds = (float) $node->lastSeen;
                    $wholeSeconds = (int) floor($seconds);
                    $microseconds = (int) round(($seconds - $wholeSeconds) * 1000000);
                    $dateTime = DateTimeImmutable::createFromFormat(
                        'U.u',
                        sprintf('%d.%06d', $wholeSeconds, $microseconds)
                    );

                    $lastCheck = $dateTime
                        ? formatGermanDateTime($dateTime, date_default_timezone_get())
                        : 'Invalid Date';
                } catch (Throwable $error) {
                    $lastCheck = 'Invalid Date';
                }
            } else {
                $lastCheck = 'Invalid Date';
            }
        }

        $rows[] = "| {$nodeId}    | {$config['name']} | {$config['os']} | {$config['ip']} | {$config['mode']}       | {$config['wg']}             | {$config['tunnel']} | {$statusVpn} | {$statusSsh} | {$sshKey} | {$lastCheck} |";
    }

    $content = "# Nodes Overview (Network Status)

| Node | Name          | OS           | IP             | Mode       | Primär WG IP       | Sekundär/SSH Tunnel | StatusVPN | StatusSSH | SSH Key (Deployed) | Letzter Check       |
|------|---------------|--------------|----------------|------------|--------------------|---------------------|-----------|-----------|---------------------|---------------------|
" . implode("\n", $rows) . "

> 💡 **Legende:** 
> - **Primär WG IP**: Die WireGuard-VPN-IP des Nodes
> - **Sekundär/SSH Tunnel**: Fallback-Mechanismus (z. B. Reverse-Tunnel)
> - **StatusVPN**: Verbunden über OpenClaw/WireGuard
> - **StatusSSH**: SSH-Zugriff via Reverse-Tunnel aktiv
> - **SSH Key (Deployed)**: Zeigt an, ob der Gateway-Schlüssel (`id_ed25519`) auf dem Ziel bereitgestellt ist
> - Letzter Stand: **{$now} CET**

*Größe: ~1.8 KB | Automatisch aktualisiert via `update-nodes-report.js`*";

    try {
        if (file_put_contents(DASHBOARD_PATH, $content) === false) {
            throw new RuntimeException('Unable to write dashboard file');
        }

        echo COLOR_GREEN . '✅ Dashboard aktualisiert:' . COLOR_RESET . ' ' . DASHBOARD_PATH . PHP_EOL;
    } catch (Throwable $error) {
        fwrite(STDERR, COLOR_RED . '❌ Fehler beim Schreiben der Datei:' . COLOR_RESET . ' ' . $error->getMessage() . PHP_EOL);
    }
}

// Hauptausführung
echo COLOR_BLUE . '🔄 Aktualisiere Nodes-Übersicht...' . COLOR_RESET . PHP_EOL;
$nodes = getNodeStatus();
updateDashboard($nodes);
