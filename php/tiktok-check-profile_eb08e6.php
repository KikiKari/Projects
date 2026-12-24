<?php
// abstraction-provenance: {"artifact_sha256": "2deb948821299208bc64b03b0d7beb33d9f879608b1fff90f9864f09035e2720", "source_sha256": "eb08e6ac444b7c9611c2c56d0b5b99c5f3d6c627dce5fb23dd375d732ee39a65", "target_language": "php"}
// tiktok-check-profile.js — portiert nach php
// Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/tiktok-check-profile.js
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py
require_once __DIR__ . '/tiktok-common.php';

use Playwright\Playwright;

function timestampIso(): string
{
    return (new DateTimeImmutable('now', new DateTimeZone('UTC')))->format('Y-m-d\TH:i:s.v\Z');
}

function humanDelay(int $min = 2000, int $max = 4000): int
{
    return random_int($min, $max);
}

function closeDSGVOBanner($page): bool
{
    $selectors = [
        'button:has-text("Verstanden")',
        '[data-e2e="cookie-banner-accept"]',
        'button:has-text("Accept")',
        'button:has-text("Akzeptieren")',
        'button:has-text("Alle akzeptieren")',
        'button:has-text("Allow all")',
        'button:has-text("Accept all")',
        'button.TUXButton:has-text("Accept")',
        '[data-testid="cookie-policy-banner-accept"]',
    ];

    foreach ($selectors as $selector) {
        try {
            $button = $page->locator($selector)->first();
            if ($button->count() > 0) {
                $button->click();
                $page->waitForTimeout(humanDelay(1000, 2000));
                return true;
            }
        } catch (Throwable $e) {
            // Weiter probieren.
        }
    }

    return false;
}

function waitForPageReady($page): bool
{
    $page->waitForTimeout(humanDelay(2000, 3000));

    $pageReady = false;
    try {
        $page->waitForSelector('text="Erneute Veröffentlichungen"', [
            'state' => 'visible',
            'timeout' => 25000,
        ]);
        $pageReady = true;
    } catch (Throwable $e) {
        try {
            $page->waitForSelector('text="Reposts"', [
                'state' => 'visible',
                'timeout' => 5000,
            ]);
            $pageReady = true;
        } catch (Throwable $e2) {
            try {
                $page->waitForLoadState('networkidle', ['timeout' => 10000]);
            } catch (Throwable $e3) {
                // Weiter.
            }
        }
    }

    $page->waitForTimeout(humanDelay(2000, 3000));

    return $pageReady;
}

function detectLiveStatus($page, string $username): array
{
    $indicators = [
        'liveIcon' => false,
        'liveBadge' => false,
        'liveBorder' => false,
        'liveLink' => false,
        'liveIndicator' => false,
    ];
    $detectionMethod = 'none';
    $liveSelectors = implode(', ', liveHrefSelectors($username));

    try {
        $liveLink = $page->locator($liveSelectors)->first();
        $liveIconVisible = false;
        try {
            $liveIconVisible = $liveLink
                ->locator('[data-e2e="live-icon"], [class*="LiveBadge"], [class*="live-indicator"]')
                ->first()
                ->isVisible();
        } catch (Throwable $e) {
            $liveIconVisible = false;
        }

        if ($liveIconVisible) {
            $indicators['liveIcon'] = true;
            $detectionMethod = 'live-icon';
            return ['isLive' => true, 'detectionMethod' => $detectionMethod, 'indicators' => $indicators];
        }
    } catch (Throwable $e) {
        // Weiter.
    }

    try {
        $liveLink = $page->locator($liveSelectors)->first();
        $liveBadgeVisible = false;
        try {
            $liveBadgeVisible = $liveLink->locator('text=/^LIVE$/i')->first()->isVisible();
        } catch (Throwable $e) {
            $liveBadgeVisible = false;
        }

        if ($liveBadgeVisible) {
            $indicators['liveBadge'] = true;
            $detectionMethod = 'live-badge';
            return ['isLive' => true, 'detectionMethod' => $detectionMethod, 'indicators' => $indicators];
        }
    } catch (Throwable $e) {
        // Weiter.
    }

    try {
        $profileSelectors = [
            '[data-e2e="user-page"] img[data-e2e="avatar"]',
            '[data-e2e="user-page"] div[data-e2e="profile-avatar"] img',
            'main header img[data-e2e="avatar"]',
            'main header [class*="avatar"] img',
        ];

        foreach ($profileSelectors as $selector) {
            $profileImg = $page->locator($selector)->first();
            if ($profileImg->count() === 0) {
                continue;
            }

            $styles = $profileImg->evaluate(
                'el => {
                    const computed = window.getComputedStyle(el);
                    const parent = el.parentElement;
                    const parentComputed = parent ? window.getComputedStyle(parent) : null;
                    const grandParent = parent ? parent.parentElement : null;
                    const grandParentComputed = grandParent ? window.getComputedStyle(grandParent) : null;
                    return {
                        borderColor: computed.borderColor,
                        outlineColor: computed.outlineColor,
                        boxShadow: computed.boxShadow,
                        parentBorderColor: parentComputed ? parentComputed.borderColor : null,
                        parentBoxShadow: parentComputed ? parentComputed.boxShadow : null,
                        grandParentBorderColor: grandParentComputed ? grandParentComputed.borderColor : null,
                        grandParentBoxShadow: grandParentComputed ? grandParentComputed.boxShadow : null
                    };
                }'
            );

            $allColors = [
                $styles['borderColor'] ?? null,
                $styles['outlineColor'] ?? null,
                $styles['parentBorderColor'] ?? null,
                $styles['grandParentBorderColor'] ?? null,
            ];
            $allShadows = [
                $styles['boxShadow'] ?? null,
                $styles['parentBoxShadow'] ?? null,
                $styles['grandParentBoxShadow'] ?? null,
            ];

            $isRed = static function ($color): bool {
                if (!$color || $color === 'none') {
                    return false;
                }

                return strpos($color, '255') !== false
                    || strpos($color, 'red') !== false
                    || strpos($color, 'rgb(254') !== false
                    || strpos($color, 'fe2c55') !== false
                    || strpos($color, '#fe2c') !== false
                    || strpos($color, 'rgb(255, 0') !== false
                    || strpos($color, 'rgb(255, 44') !== false;
            };

            $hasRedColor = false;
            foreach ($allColors as $color) {
                if ($isRed($color)) {
                    $hasRedColor = true;
                    break;
                }
            }

            $hasRedShadow = false;
            foreach ($allShadows as $shadow) {
                if ($shadow && $isRed($shadow)) {
                    $hasRedShadow = true;
                    break;
                }
            }

            if ($hasRedColor || $hasRedShadow) {
                $indicators['liveBorder'] = true;
                $detectionMethod = 'live-border';
                return ['isLive' => true, 'detectionMethod' => $detectionMethod, 'indicators' => $indicators];
            }
        }
    } catch (Throwable $e) {
        // Weiter.
    }

    try {
        $liveLink = $page->locator($liveSelectors)->first();
        $liveIndicatorVisible = false;
        try {
            $liveIndicatorVisible = $liveLink
                ->locator('[class*="live-indicator"], div[class*="LiveBadge"]')
                ->first()
                ->isVisible();
        } catch (Throwable $e) {
            $liveIndicatorVisible = false;
        }

        if ($liveIndicatorVisible) {
            $indicators['liveIndicator'] = true;
            $detectionMethod = 'live-indicator';
            return ['isLive' => true, 'detectionMethod' => $detectionMethod, 'indicators' => $indicators];
        }
    } catch (Throwable $e) {
        // Weiter.
    }

    try {
        $liveLink = $page->locator($liveSelectors)->first();
        $liveLinkVisible = false;
        try {
            $liveLinkVisible = $liveLink->isVisible();
        } catch (Throwable $e) {
            $liveLinkVisible = false;
        }

        if ($liveLinkVisible) {
            $indicators['liveLink'] = true;
            $detectionMethod = 'live-link';
            return ['isLive' => true, 'detectionMethod' => $detectionMethod, 'indicators' => $indicators];
        }
    } catch (Throwable $e) {
        // Weiter.
    }

    return ['isLive' => false, 'detectionMethod' => $detectionMethod, 'indicators' => $indicators];
}

function inspectDirectLiveState($page, string $username): array
{
    $successfulStreamResponse = false;
    $responseHandler = static function ($response) use (&$successfulStreamResponse): void {
        if (isSuccessfulStreamResponse($response->status(), $response->url())) {
            $successfulStreamResponse = true;
        }
    };

    $page->on('response', $responseHandler);

    try {
        $page->goto("https://www.tiktok.com/@{$username}/live", [
            'waitUntil' => 'domcontentloaded',
            'timeout' => 30000,
        ]);
        $page->waitForTimeout(humanDelay(8000, 10000));

        $currentUrl = parse_url($page->url());
        $bodyText = '';
        try {
            $bodyText = $page->locator('body')->innerText();
        } catch (Throwable $e) {
            $bodyText = '';
        }

        return classifyDirectLiveState([
            'username' => $username,
            'currentPath' => $currentUrl['path'] ?? '/',
            'title' => $page->title(),
            'bodyText' => $bodyText,
            'successfulStreamResponse' => $successfulStreamResponse,
        ]);
    } catch (Throwable $error) {
        return ['status' => 'technical_error', 'reason' => $error->getMessage()];
    } finally {
        $page->off('response', $responseHandler);
    }
}

function jsonOutput(array $value, bool $pretty = false): string
{
    return json_encode(
        $value,
        ($pretty ? JSON_PRETTY_PRINT : 0) | JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR
    );
}

try {
    $username = normalizeUsername($argv[1] ?? null);
} catch (Throwable $error) {
    fwrite(STDERR, "Usage: php tiktok-check-profile.php <username>\n");
    fwrite(STDERR, $error->getMessage() . "\n");
    exit(64);
}

enforceLoadLimit('playwright_enhanced');

function checkLiveStatus(string $username): string
{
    $browser = null;

    try {
        $playwright = Playwright::create();
        $chromium = $playwright->chromium();

        try {
            $executablePath = $chromium->executablePath();
            if (!is_file($executablePath) || !is_executable($executablePath)) {
                throw new RuntimeException('Chromium executable is missing or not executable.');
            }
        } catch (Throwable $error) {
            fwrite(STDERR, jsonOutput([
                'error' => true,
                'status' => 'dependency_missing',
                'method' => 'playwright_enhanced',
                'message' => 'Playwright Chromium unavailable: ' . $error->getMessage(),
                'timestamp' => timestampIso(),
            ]) . "\n");
            exit(2);
        }

        $browser = $chromium->launch(['headless' => true]);
        $context = $browser->newContext([
            'userAgent' => 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
            'viewport' => ['width' => 1920, 'height' => 1080],
        ]);
        $page = $context->newPage();

        $page->goto("https://www.tiktok.com/@{$username}", [
            'waitUntil' => 'domcontentloaded',
            'timeout' => 30000,
        ]);

        $bannerClosed = closeDSGVOBanner($page);
        $pageReady = waitForPageReady($page);

        if (getenv('DEBUG') === '1') {
            $page->screenshot([
                'path' => "/tmp/tiktok-{$username}-v2.png",
                'fullPage' => true,
            ]);
        }

        $liveResult = detectLiveStatus($page, $username);
        $directResult = inspectDirectLiveState($page, $username);

        if ($directResult['status'] === 'restricted') {
            $finalStatus = 'restricted';
        } elseif ($liveResult['isLive'] || $directResult['status'] === 'live') {
            $finalStatus = 'live';
        } else {
            $finalStatus = $directResult['status'];
        }

        $result = [
            'username' => $username,
            'status' => $finalStatus,
            'isLive' => $finalStatus === 'live' || $finalStatus === 'restricted',
            'detectionMethod' => $directResult['status'] === 'restricted'
                ? 'account-live-restricted'
                : $liveResult['detectionMethod'],
            'isAgeRestricted' => $finalStatus === 'restricted',
            'ageRestrictionReason' => $finalStatus === 'restricted'
                ? ($directResult['reason'] ?? null)
                : null,
            'indicators' => $liveResult['indicators'],
            'bannerClosed' => $bannerClosed,
            'pageFullyLoaded' => $pageReady,
            'timestamp' => timestampIso(),
            'version' => '2.1',
        ];

        echo jsonOutput($result, true) . "\n";
        return $finalStatus;
    } catch (Throwable $error) {
        $result = [
            'username' => $username,
            'isLive' => false,
            'status' => 'technical_error',
            'detectionMethod' => 'error',
            'isAgeRestricted' => false,
            'ageRestrictionReason' => null,
            'indicators' => new stdClass(),
            'error' => $error->getMessage(),
            'timestamp' => timestampIso(),
            'version' => 2,
        ];

        fwrite(STDERR, jsonOutput($result, true) . "\n");
        return 'technical_error';
    } finally {
        if ($browser !== null) {
            try {
                $browser->close();
            } catch (Throwable $e) {
                // Browser-Ressourcen bestmöglich schließen.
            }
        }
    }
}

$status = checkLiveStatus($username);

if ($status === 'live') {
    exit(0);
}
if ($status === 'offline' || $status === 'restricted') {
    exit(1);
}
exit(2);
