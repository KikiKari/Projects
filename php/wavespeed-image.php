<?php
// abstraction-provenance: {"artifact_sha256": "f2bfb042b5923a9170ed3a0c6a2890c5f8273444abc2737a585d77e398f21d91", "source_sha256": "ee8d639d71e2971227d28f536f79360e06143dd39afa48f1fa56db29b7967ed0", "target_language": "php"}
// wavespeed-image.js — portiert nach php
// Quelle: javascript, OpenClaw@gateway1:scripts/wavespeed-image.js
// auch in: OpenClaw@gateway2:scripts/wavespeed-image.js
// auch in: OpenClaw@gateway2:wavespeed-image.js
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py
/**
 * WaveSpeed Image Analysis Tool
 * Nur auf Anfrage des Benutzers — kostenpflichtig ($0.14/Bild)
 */

const API_BASE = 'https://api.wavespeed.ai/v1';
const MAX_IMAGES = 7;
const PRICE_PER_IMAGE = 0.14;

$bananaToken = getenv('BANANA_TOKEN');

function showUsage(): void
{
    echo "\nUsage: wavespeed-image <command> [options]\n\n"
        . "Commands:\n"
        . "  analyze <image...>    Analyze one or more images\n\n"
        . "Options:\n"
        . "  --prompt <text>       Analysis prompt (required)\n"
        . "  --dry-run             Show cost without executing\n"
        . "  -h, --help            Show this help\n\n"
        . "Examples:\n"
        . "  wavespeed-image analyze photo.jpg --prompt \"What's in this image?\"\n"
        . "  wavespeed-image analyze img1.jpg img2.jpg --prompt \"Compare these\"\n\n";
}

function showCostWarning(int $imageCount): void
{
    $totalCost = number_format($imageCount * PRICE_PER_IMAGE, 2, '.', '');
    $countText = str_pad((string) $imageCount, 44);
    $priceText = str_pad((string) PRICE_PER_IMAGE, 43);
    $totalText = str_pad($totalCost, 44);

    echo "\n"
        . "╔════════════════════════════════════════════════════════════╗\n"
        . "║  ⚠️  KOSTENHINWEIS — WaveSpeed Image Analysis              ║\n"
        . "╠════════════════════════════════════════════════════════════╣\n"
        . "║  Anzahl Bilder: {$countText}║\n"
        . "║  Preis pro Bild: $" . $priceText . "║\n"
        . "║  Gesamtkosten: ~$" . $totalText . "║\n"
        . "╠════════════════════════════════════════════════════════════╣\n"
        . "║  Abrechnung über dein WaveSpeed Guthaben                   ║\n"
        . "║  https://wavespeed.ai/account/billing                      ║\n"
        . "╚════════════════════════════════════════════════════════════╝\n\n";
}

function confirmExecution(array $argv): bool
{
    // In OpenClaw context, this would be handled by the system.
    // For CLI: require an explicit --confirm flag.
    return in_array('--confirm', $argv, true);
}

function analyzeImages(array $imagePaths, string $prompt): array
{
    echo "\n🖼️  Analysiere " . count($imagePaths) . " Bilder...\n";
    echo "📝 Prompt: \"{$prompt}\"\n";
    echo "\n⏳ Anfrage wird gesendet...\n\n";

    // Return a simulated response.
    $results = [];
    foreach ($imagePaths as $imagePath) {
        $file = basename($imagePath);
        $results[] = [
            'file' => $file,
            'analysis' => "[Analyse-Ergebnis für {$file} würde hier stehen]",
        ];
    }

    return [
        'success' => true,
        'results' => $results,
    ];
}

function main(array $argv, $bananaToken): void
{
    if (count($argv) === 0 || in_array('-h', $argv, true) || in_array('--help', $argv, true)) {
        showUsage();
        exit(0);
    }

    if (!$bananaToken) {
        fwrite(STDERR, "❌ Fehler: BANANA_TOKEN nicht gesetzt in ~/.config/openclaw/env\n");
        exit(1);
    }

    $command = $argv[0];

    if ($command === 'analyze') {
        $imagePaths = [];
        $prompt = '';
        $i = 1;

        while ($i < count($argv)) {
            if ($argv[$i] === '--prompt') {
                $i++;
                $prompt = $argv[$i] ?? '';
            } elseif ($argv[$i] === '--dry-run' || $argv[$i] === '--confirm') {
                // Skip flags handled elsewhere.
            } elseif (!str_starts_with($argv[$i], '--')) {
                $imagePaths[] = $argv[$i];
            }
            $i++;
        }

        if (count($imagePaths) === 0) {
            fwrite(STDERR, "❌ Fehler: Mindestens ein Bild-Pfad erforderlich\n");
            exit(1);
        }

        if (count($imagePaths) > MAX_IMAGES) {
            fwrite(STDERR, "❌ Fehler: Maximum " . MAX_IMAGES . " Bilder erlaubt\n");
            exit(1);
        }

        if (!$prompt) {
            fwrite(STDERR, "❌ Fehler: --prompt erforderlich\n");
            exit(1);
        }

        foreach ($imagePaths as $imagePath) {
            if (!file_exists($imagePath)) {
                fwrite(STDERR, "❌ Fehler: Datei nicht gefunden: {$imagePath}\n");
                exit(1);
            }
        }

        showCostWarning(count($imagePaths));

        if (in_array('--dry-run', $argv, true)) {
            echo "✅ Dry-run: Keine API-Anfrage gesendet\n\n";
            exit(0);
        }

        if (!confirmExecution($argv)) {
            echo "\n⚠️  Hinweis: Füge --confirm hinzu um die Anfrage auszuführen\n";
            echo "   Befehl: wavespeed-image analyze " . implode(' ', $imagePaths)
                . " --prompt \"{$prompt}\" --confirm\n\n";
            exit(0);
        }

        $result = analyzeImages($imagePaths, $prompt);

        if ($result['success']) {
            echo "✅ Analyse abgeschlossen\n\n";
            foreach ($result['results'] as $item) {
                echo "📄 {$item['file']}:\n";
                echo "   {$item['analysis']}\n\n";
            }
        }
    } else {
        fwrite(STDERR, "❌ Unbekannter Befehl: {$command}\n");
        showUsage();
        exit(1);
    }
}

try {
    main(array_slice($argv, 1), $bananaToken);
} catch (Throwable $error) {
    fwrite(STDERR, "❌ Fehler: " . $error->getMessage() . "\n");
    exit(1);
}
