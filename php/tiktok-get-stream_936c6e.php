<?php
// abstraction-provenance: {"artifact_sha256": "5f90decb3c9f49951830b2f2f191a3fc8c9e87cfd34981c5fba152eb3a87efa4", "source_sha256": "936c6e8c471f328a11317781bf628366871738b72e1e4ece900691507231dd15", "target_language": "php"}
// tiktok-get-stream.js — portiert nach php
// Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live/scripts/tiktok-get-stream.js
// Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py
/**
 * Basic TikTok LIVE URL extractor.
 *
 * Accepts only observed HTTPS TikTok-CDN .flv responses with HTTP 2xx.
 * Success writes one naked URL to stdout. Offline/no URL exits 1, dependency
 * or technical failure exits 2, and preflight overload exits 75.
 */

declare(strict_types=1);

require_once __DIR__ . '/tiktok-common.php';

use Symfony\Component\Panther\Client;
use Symfony\Component\Panther\DomCrawler\Crawler;

// Parse command line arguments
if ($argc < 2) {
    fwrite(STDERR, "Usage: php tiktok-get-stream.php <username>\n");
    exit(64);
}

$username = $argv[1];
try {
    $username = normalizeUsername($username);
} catch (Exception $error) {
    fwrite(STDERR, "Usage: php tiktok-get-stream.php <username>\n");
    fwrite(STDERR, $error->getMessage() . "\n");
    exit(64);
}

enforceLoadLimit('playwright_network_basic');

$jsonOutput = in_array('--json', $argv);
if (forcedOffline('playwright_network_basic', $username)) {
    exit(1);
}

function getStreamUrl(string $username, bool $jsonOutput): int {
    // Check if Panther/Chromium is available
    $client = Client::createChromeClient();
    $browserPath = $client->getChromeDriver()->getBinary();
    if (!is_executable($browserPath)) {
        $error = new Exception("Chromium binary not executable: {$browserPath}");
        fwrite(STDERR, json_encode([
            'error' => true,
            'status' => 'dependency_missing',
            'method' => 'playwright_network_basic',
            'message' => $error->getMessage(),
            'timestamp' => (new DateTime())->format(DateTime::ATOM)
        ]) . "\n");
        return 2;
    }

    $flvUrls = [];
    $maxCollectedUrls = 100;

    try {
        $client = Client::createChromeClient([], [], [
            'chrome-args' => '--headless --no-sandbox --disable-dev-shm-usage'
        ]);
        $client->request('GET', "https://www.tiktok.com/@{$username}/live", [], [], [
            'HTTP_USER_AGENT' => 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36'
        ]);

        // Wait for page load
        $client->wait(60)->until(
            Client::findElementByXPath('//body')
        );

        // Wait for potential DSGVO/consent dialogs
        usleep(3000000);

        // Accept cookies if present
        try {
            $acceptButton = $client->findElement(WebDriverBy::cssSelector('button[data-e2e="cookie-banner-accept"]'));
            if ($acceptButton) {
                $acceptButton->click();
                usleep(1000000);
            }
        } catch (Exception $e) {
            // Ignore if no cookie banner
        }

        // Wait for stream to load (5-10 seconds typically)
        usleep(8000000);

        // Try to trigger video play if needed
        try {
            $video = $client->findElement(WebDriverBy::cssSelector('video'));
            if ($video) {
                $client->executeScript('arguments[0].play();', [$video]);
                usleep(3000000);
            }
        } catch (Exception $e) {
            // Ignore if no video element
        }

        // Collect FLV URLs from network logs
        $logs = $client->getWebDriver()->getLog('performance');
        foreach ($logs as $log) {
            $message = json_decode($log['message'], true);
            if (!$message || !isset($message['message']['params']['response'])) {
                continue;
            }
            $response = $message['message']['params']['response'];
            $url = $response['url'] ?? '';
            $status = $response['status'] ?? 0;

            if (
                count($flvUrls) < $maxCollectedUrls &&
                isSuccessfulStreamResponse($status, $url)
            ) {
                $flvUrls[] = [
                    'url' => $url,
                    'status' => $status,
                    'timestamp' => (new DateTime())->format(DateTime::ATOM)
                ];
            }
        }

        if (count($flvUrls) > 0) {
            // Deduplicate URLs
            $uniqueUrls = [];
            $seenUrls = [];
            foreach ($flvUrls as $item) {
                if (!isset($seenUrls[$item['url']])) {
                    $seenUrls[$item['url']] = true;
                    $uniqueUrls[] = $item;
                }
            }

            // Sort by quality indicator (if present in URL)
            usort($uniqueUrls, function ($a, $b) {
                $getQuality = function ($url) {
                    $match = [];
                    if (preg_match('/(\d+)p/', $url, $match)) {
                        return (int)$match[1];
                    }
                    return 0;
                };
                return $getQuality($b['url']) - $getQuality($a['url']);
            });

            $result = [
                'success' => true,
                'status' => 'live',
                'method' => 'playwright',
                'username' => $username,
                'isLive' => true,
                'streamCount' => count($uniqueUrls),
                'streams' => array_map(function ($item) {
                    return [
                        ...$item,
                        'quality' => qualityKeyFromUrl($item['url'])
                    ];
                }, array_slice($uniqueUrls, 0, 10)),
                'url' => $uniqueUrls[0]['url'],
                'timestamp' => (new DateTime())->format(DateTime::ATOM)
            ];

            if ($jsonOutput) {
                echo json_encode($result, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES) . "\n";
            } else {
                echo $uniqueUrls[0]['url'] . "\n";
            }
            return 0;
        } else {
            fwrite(STDERR, json_encode([
                'success' => false,
                'status' => 'offline',
                'method' => 'playwright',
                'username' => $username,
                'isLive' => false,
                'error' => 'No stream URLs found - user may not be live',
                'timestamp' => (new DateTime())->format(DateTime::ATOM)
            ]) . "\n");
            return 1;
        }

    } catch (Exception $error) {
        fwrite(STDERR, json_encode([
            'error' => true,
            'status' => 'technical_error',
            'method' => 'playwright',
            'message' => $error->getMessage(),
            'timestamp' => (new DateTime())->format(DateTime::ATOM)
        ]) . "\n");
        return 2;
    }
}

exit(getStreamUrl($username, $jsonOutput));
