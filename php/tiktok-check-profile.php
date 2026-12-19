<?php
// abstraction-provenance: {"artifact_sha256": "8b5565e29b243200c4fbb1da28f54a9b838ee5a30bdc175fd64147a61baef76a", "source_sha256": "26a823a8fe0d3b94a8c9958ec8cf150765ddf3654a8806c9cc62eae06d9632db", "target_language": "php"}
// tiktok-check-profile.js — portiert nach php
// Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live/scripts/tiktok-check-profile.js
// Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py
/**
 * Basic TikTok LIVE profile checker.
 *
 * Scopes every signal to the requested account and ignores unrelated sidebar
 * LIVE labels. This profile-only checker does not classify restricted LIVE;
 * use the enhanced checker or dispatcher for that distinction.
 *
 * Exit 0 = account-specific LIVE, 1 = offline, 2 = dependency/technical
 * failure, 75 = overloaded before Playwright startup.
 */

declare(strict_types=1);

use function getenv;
use function json_encode;
use function json_decode;
use function file_exists;
use function is_executable;
use function is_readable;
use function is_writable;
use function tempnam;
use function unlink;
use function fwrite;
use function fclose;
use function fopen;
use function stream_get_contents;
use function preg_match;
use function preg_replace;
use function trim;
use function strlen;
use function strpos;
use function explode;
use function implode;
use function array_merge;
use function array_filter;
use function array_values;
use function array_key_exists;
use function count;
use function sleep;
use function usleep;

// Simulate require('./tiktok-common')
require_once __DIR__ . '/tiktok-common.php';

use function TikTokCommon\enforceLoadLimit;
use function TikTokCommon\liveHrefSelectors;
use function TikTokCommon\normalizeUsername;

// Check if username argument is provided
if ($argc < 3) {
    fwrite(STDERR, "Usage: php tiktok-check-profile.php <username>\n");
    exit(64);
}

$username = null;
try {
    $username = normalizeUsername($argv[2]);
} catch (Exception $error) {
    fwrite(STDERR, "Usage: php tiktok-check-profile.php <username>\n");
    fwrite(STDERR, $error->getMessage() . "\n");
    exit(64);
}

enforceLoadLimit('playwright_basic');

// Check if Playwright Chromium is available
$chromiumPath = getenv('PLAYWRIGHT_CHROMIUM_PATH') ?: '/usr/bin/chromium-browser';
if (!file_exists($chromiumPath) || !is_executable($chromiumPath)) {
    fwrite(STDERR, json_encode([
        'error' => true,
        'status' => 'dependency_missing',
        'method' => 'playwright_basic',
        'message' => "Playwright Chromium unavailable: Chromium binary not found or not executable",
        'timestamp' => date('c')
    ], JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES) . "\n");
    exit(2);
}

// Start Playwright process
$process = proc_open(
    "playwright run-server --port=0",
    [
        1 => ['pipe', 'w'],
        2 => ['pipe', 'w']
    ],
    $pipes
);

if (!is_resource($process)) {
    fwrite(STDERR, json_encode([
        'error' => true,
        'status' => 'technical_error',
        'message' => 'Failed to start Playwright server',
        'timestamp' => date('c')
    ], JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES) . "\n");
    exit(2);
}

// Read port from stdout
$stdout = stream_get_contents($pipes[1]);
fclose($pipes[1]);

$stderr = stream_get_contents($pipes[2]);
fclose($pipes[2]);

// Extract port from output like "Server started on ws://127.0.0.1:XXXXX"
$port = null;
if (preg_match('/ws:\/\/127\.0\.0\.1:(\d+)/', $stdout, $matches)) {
    $port = (int)$matches[1];
} else {
    fwrite(STDERR, json_encode([
        'error' => true,
        'status' => 'technical_error',
        'message' => 'Failed to parse Playwright server port',
        'stderr' => $stderr,
        'timestamp' => date('c')
    ], JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES) . "\n");
    proc_close($process);
    exit(2);
}

// Wait for server to be ready
$ready = false;
for ($i = 0; $i < 10; $i++) {
    $fp = @fsockopen("127.0.0.1", $port, $errno, $errstr, 1);
    if ($fp) {
        fclose($fp);
        $ready = true;
        break;
    }
    usleep(200000);
}
if (!$ready) {
    fwrite(STDERR, json_encode([
        'error' => true,
        'status' => 'overloaded',
        'message' => 'Playwright server not ready after startup',
        'timestamp' => date('c')
    ], JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES) . "\n");
    proc_close($process);
    exit(75);
}

// Create temporary script to run in browser
$script = <<<JS
(async () => {
    const { chromium } = require('playwright');
    
    const browser = await chromium.connectOverCDP('ws://127.0.0.1:{$port}/devtools/remote');
    const context = await browser.newContext({
        userAgent: 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
        viewport: { width: 1920, height: 1080 }
    });
    const page = await context.newPage();
    
    try {
        // Navigate to profile
        await page.goto('https://www.tiktok.com/@{$username}', { 
            waitUntil: 'domcontentloaded',
            timeout: 30000 
        });
        
        // Warte auf initialen Seitenaufbau
        await page.waitForTimeout(2000);
        
        // DSGVO-Banner schließen - mehrere Varianten probieren
        // Variante 1: "Verstanden" Button (deutsch)
        const verstandenButton = await page.$('button:has-text("Verstanden"), [data-e2e="cookie-banner-accept"], button:has-text("Accept")');
        if (verstandenButton) {
            await verstandenButton.click().catch(() => {});
            await page.waitForTimeout(1000);
        }
        
        // Variante 2: Andere Cookie-Buttons
        const cookieSelectors = [
            'button:has-text("Akzeptieren")',
            'button:has-text("Alle akzeptieren")',
            'button:has-text("Allow all")',
            'button:has-text("Accept all")',
            'button.TUXButton:has-text("Accept")',
            '[data-testid="cookie-policy-banner-accept"]'
        ];
        
        for (const selector of cookieSelectors) {
            const btn = await page.$(selector);
            if (btn) {
                await btn.click().catch(() => {});
                await page.waitForTimeout(500);
                break;
            }
        }
        
        // Warte auf vollständiges Laden ("Erneute Veröffentlichungen" Reiter)
        await page.waitForTimeout(3000);
        
        // Zusätzlich warte auf network idle für API-Calls
        try {
            await page.waitForLoadState('networkidle', { timeout: 5000 });
        } catch (e) {
            // Ignorieren - Seite sollte trotzdem genug geladen sein
        }
        
        // Nochmal warten für Live-Status-Prüfung durch TikTok
        await page.waitForTimeout(2000);
        
        // Screenshot für Debugging (optional, nur wenn DEBUG=1)
        if (process.env.DEBUG === '1') {
            await page.screenshot({ path: '/tmp/tiktok-{$username}.png' });
        }
        
        // Account-scoped LIVE indicators only. Sidebar/recommendation labels
        // are outside the exact /@username/live link and never count.
        // Method 1: live icon inside the exact account link
        const liveLink = page.locator({{LIVE_HREF_SELECTORS}}.join(', ')).first();
        const hasLiveLink = await liveLink.isVisible().catch(() => false);
        const liveIconVisible = hasLiveLink &&
            await liveLink.locator(
                '[data-e2e="live-icon"], [class*="LiveBadge"], [class*="live-indicator"]'
            ).first().isVisible().catch(() => false);
        
        // Method 2: exact LIVE text/badge inside the account link
        const liveBadge = hasLiveLink
            ? liveLink.locator('text=/^LIVE$/i').first()
            : page.locator('body > __never_match__');
        const liveBadgeVisible = await liveBadge.isVisible().catch(() => false);
        
        // Method 3: Live-Rahmen am Profilkopf/Avatar
        const profileSelectors = [
            '[data-e2e="user-page"] img[data-e2e="avatar"]',
            '[data-e2e="user-page"] div[data-e2e="profile-avatar"] img',
            'main header img[data-e2e="avatar"]',
            'main header [class*="avatar"] img'
        ];
        
        let hasLiveBorder = false;
        for (const selector of profileSelectors) {
            const profileImg = await page.$(selector);
            if (profileImg) {
                const styles = await profileImg.evaluate(el => {
                    const computed = window.getComputedStyle(el);
                    const parent = el.parentElement;
                    const parentComputed = parent ? window.getComputedStyle(parent) : null;
                    return {
                        borderColor: computed.borderColor,
                        borderStyle: computed.borderStyle,
                        borderWidth: computed.borderWidth,
                        outlineColor: computed.outlineColor,
                        boxShadow: computed.boxShadow,
                        parentBorderColor: parentComputed ? parentComputed.borderColor : null,
                        parentBorderStyle: parentComputed ? parentComputed.borderStyle : null,
                        parentBorderWidth: parentComputed ? parentComputed.borderWidth : null
                    };
                });
                
                // Prüfe auf rote/live-farbige Rahmen
                const redIndicators = [
                    styles.borderColor,
                    styles.outlineColor,
                    styles.parentBorderColor
                ];
                
                for (const color of redIndicators) {
                    if (color && (color.includes('255') || color.includes('red') || color.includes('rgb(254') || color.includes('fe2c55') || color.includes('#fe2c'))) {
                        hasLiveBorder = true;
                        break;
                    }
                }
                
                // Box-Shadow für Live-Indikator (TikTok nutzt oft Glow-Effekte)
                if (styles.boxShadow && (styles.boxShadow.includes('255') || styles.boxShadow.includes('254'))) {
                    hasLiveBorder = true;
                }
                
                if (hasLiveBorder) break;
            }
        }
        
        // Method 4: exact account LIVE link
        // Method 5: live indicator inside that account link
        const liveIndicatorVisible = hasLiveLink &&
            await liveLink.locator(
                '[class*="live-indicator"], div[class*="LiveBadge"]'
            ).first().isVisible().catch(() => false);
        
        const isLive =
            hasLiveLink ||
            hasLiveBorder ||
            liveIconVisible ||
            liveIndicatorVisible ||
            liveBadgeVisible;
        
        console.log(JSON.stringify({
            username: '{$username}',
            isLive,
            timestamp: new Date().toISOString(),
            indicators: {
                liveIcon: liveIconVisible,
                liveBadge: liveBadgeVisible,
                liveBorder: hasLiveBorder,
                liveLink: hasLiveLink,
                liveIndicator: liveIndicatorVisible
            }
        }, null, 2));
        
        return isLive;
        
    } catch (error) {
        console.error(JSON.stringify({
            error: true,
            status: 'technical_error',
            message: error.message,
            stack: error.stack,
            timestamp: new Date().toISOString()
        }));
        return null;
    } finally {
        await browser.close();
    }
})();
JS;

// Replace placeholder with actual selectors
$script = str_replace('{{LIVE_HREF_SELECTORS}}', json_encode(liveHrefSelectors($username)), $script);

// Write script to temp file
$scriptFile = tempnam(sys_get_temp_dir(), 'tiktok-playwright-');
file_put_contents($scriptFile, $script);

// Run the script with Node.js
$nodeProcess = proc_open(
    "node " . escapeshellarg($scriptFile),
    [
        1 => ['pipe', 'w'],
        2 => ['pipe', 'w']
    ],
    $nodePipes
);

if (!is_resource($nodeProcess)) {
    fwrite(STDERR, json_encode([
        'error' => true,
        'status' => 'technical_error',
        'message' => 'Failed to start Node.js process',
        'timestamp' => date('c')
    ], JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES) . "\n");
    unlink($scriptFile);
    proc_close($process);
    exit(2);
}

// Read output
$output = stream_get_contents($nodePipes[1]);
fclose($nodePipes[1]);

$nodeStderr = stream_get_contents($nodePipes[2]);
fclose($nodePipes[2]);

$exitCode = proc_close($nodeProcess);
unlink($scriptFile);

// Parse output
if ($exitCode === 0 && $output) {
    $result = json_decode($output, true);
    if ($result && isset($result['isLive'])) {
        $isLive = $result['isLive'];
        fwrite(STDOUT, json_encode($result, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES) . "\n");
        proc_close($process);
        exit($isLive ? 0 : 1);
    }
}

// Error case
fwrite(STDERR, json_encode([
    'error' => true,
    'status' => 'technical_error',
    'message' => 'Failed to determine live status',
    'node_stderr' => $nodeStderr,
    'timestamp' => date('c')
], JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES) . "\n");

proc_close($process);
exit(2);
