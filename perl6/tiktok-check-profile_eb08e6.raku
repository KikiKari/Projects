#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "d54f3d6df3afe1041653d2592143ed6a52c23fed34b9ebf6c1d6d99e5275a347", "source_sha256": "eb08e6ac444b7c9611c2c56d0b5b99c5f3d6c627dce5fb23dd375d732ee39a65", "target_language": "perl6"}
# tiktok-check-profile.js — portiert nach perl6
# Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/tiktok-check-profile.js
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

use JSON::Fast;

my $bridge = q:to/JS/;
const { chromium } = require('playwright');
const fs = require('fs');
const {
    classifyDirectLiveState,
    enforceLoadLimit,
    isSuccessfulStreamResponse,
    liveHrefSelectors,
    normalizeUsername
} = require('./tiktok-common');

(async () => {
    let username;
    try {
        username = normalizeUsername(process.argv[1]);
    } catch (error) {
        process.stdout.write(JSON.stringify({
            channel: 'stderr',
            usage: true,
            message: error.message
        }));
        return;
    }

    try {
        enforceLoadLimit('playwright_enhanced');
    } catch (error) {
        process.stdout.write(JSON.stringify({
            channel: 'stderr',
            usage: false,
            message: error.message
        }));
        return;
    }

    function humanDelay(min = 2000, max = 4000) {
        return Math.floor(Math.random() * (max - min + 1)) + min;
    }

    async function closeDSGVOBanner(page) {
        const selectors = [
            'button:has-text("Verstanden")',
            '[data-e2e="cookie-banner-accept"]',
            'button:has-text("Accept")',
            'button:has-text("Akzeptieren")',
            'button:has-text("Alle akzeptieren")',
            'button:has-text("Allow all")',
            'button:has-text("Accept all")',
            'button.TUXButton:has-text("Accept")',
            '[data-testid="cookie-policy-banner-accept"]'
        ];

        for (const selector of selectors) {
            try {
                const button = await page.$(selector);
                if (button) {
                    await button.click();
                    await page.waitForTimeout(humanDelay(1000, 2000));
                    return true;
                }
            } catch (error) {
                // Weiter probieren.
            }
        }
        return false;
    }

    async function waitForPageReady(page) {
        await page.waitForTimeout(humanDelay(2000, 3000));

        let pageReady = false;
        try {
            await page.waitForSelector('text="Erneute Veröffentlichungen"', {
                state: 'visible',
                timeout: 25000
            });
            pageReady = true;
        } catch (error) {
            try {
                await page.waitForSelector('text="Reposts"', {
                    state: 'visible',
                    timeout: 5000
                });
                pageReady = true;
            } catch (fallbackError) {
                try {
                    await page.waitForLoadState('networkidle', { timeout: 10000 });
                } catch (idleError) {
                    // Weiter.
                }
            }
        }

        await page.waitForTimeout(humanDelay(2000, 3000));
        return pageReady;
    }

    async function detectLiveStatus(page, username) {
        const indicators = {
            liveIcon: false,
            liveBadge: false,
            liveBorder: false,
            liveLink: false,
            liveIndicator: false
        };

        try {
            const liveLink = page.locator(liveHrefSelectors(username).join(', ')).first();
            const visible = await liveLink.locator(
                '[data-e2e="live-icon"], [class*="LiveBadge"], [class*="live-indicator"]'
            ).first().isVisible().catch(() => false);
            if (visible) {
                indicators.liveIcon = true;
                return { isLive: true, detectionMethod: 'live-icon', indicators };
            }
        } catch (error) {
            // Weiter.
        }

        try {
            const liveLink = page.locator(liveHrefSelectors(username).join(', ')).first();
            const visible = await liveLink.locator('text=/^LIVE$/i')
                .first().isVisible().catch(() => false);
            if (visible) {
                indicators.liveBadge = true;
                return { isLive: true, detectionMethod: 'live-badge', indicators };
            }
        } catch (error) {
            // Weiter.
        }

        try {
            const profileSelectors = [
                '[data-e2e="user-page"] img[data-e2e="avatar"]',
                '[data-e2e="user-page"] div[data-e2e="profile-avatar"] img',
                'main header img[data-e2e="avatar"]',
                'main header [class*="avatar"] img'
            ];

            for (const selector of profileSelectors) {
                const image = await page.$(selector);
                if (!image) continue;

                const styles = await image.evaluate(el => {
                    const computed = window.getComputedStyle(el);
                    const parent = el.parentElement;
                    const parentComputed = parent ? window.getComputedStyle(parent) : null;
                    const grandParent = parent ? parent.parentElement : null;
                    const grandParentComputed = grandParent
                        ? window.getComputedStyle(grandParent)
                        : null;
                    return {
                        borderColor: computed.borderColor,
                        outlineColor: computed.outlineColor,
                        boxShadow: computed.boxShadow,
                        parentBorderColor: parentComputed ? parentComputed.borderColor : null,
                        parentBoxShadow: parentComputed ? parentComputed.boxShadow : null,
                        grandParentBorderColor: grandParentComputed
                            ? grandParentComputed.borderColor
                            : null,
                        grandParentBoxShadow: grandParentComputed
                            ? grandParentComputed.boxShadow
                            : null
                    };
                });

                const colors = [
                    styles.borderColor,
                    styles.outlineColor,
                    styles.parentBorderColor,
                    styles.grandParentBorderColor
                ];
                const shadows = [
                    styles.boxShadow,
                    styles.parentBoxShadow,
                    styles.grandParentBoxShadow
                ];
                const isRed = color => {
                    if (!color || color === 'none') return false;
                    return color.includes('255') || color.includes('red') ||
                        color.includes('rgb(254') || color.includes('fe2c55') ||
                        color.includes('#fe2c') || color.includes('rgb(255, 0') ||
                        color.includes('rgb(255, 44');
                };

                if (colors.some(isRed) || shadows.some(shadow => shadow && isRed(shadow))) {
                    indicators.liveBorder = true;
                    return { isLive: true, detectionMethod: 'live-border', indicators };
                }
            }
        } catch (error) {
            // Weiter.
        }

        try {
            const liveLink = page.locator(liveHrefSelectors(username).join(', ')).first();
            const visible = await liveLink.locator(
                '[class*="live-indicator"], div[class*="LiveBadge"]'
            ).first().isVisible().catch(() => false);
            if (visible) {
                indicators.liveIndicator = true;
                return { isLive: true, detectionMethod: 'live-indicator', indicators };
            }
        } catch (error) {
            // Weiter.
        }

        try {
            const liveLink = page.locator(liveHrefSelectors(username).join(', ')).first();
            if (await liveLink.isVisible().catch(() => false)) {
                indicators.liveLink = true;
                return { isLive: true, detectionMethod: 'live-link', indicators };
            }
        } catch (error) {
            // Weiter.
        }

        return { isLive: false, detectionMethod: 'none', indicators };
    }

    async function inspectDirectLiveState(page, username) {
        let successfulStreamResponse = false;
        const responseHandler = response => {
            if (isSuccessfulStreamResponse(response.status(), response.url())) {
                successfulStreamResponse = true;
            }
        };

        page.on('response', responseHandler);
        try {
            await page.goto(`https://www.tiktok.com/@${username}/live`, {
                waitUntil: 'domcontentloaded',
                timeout: 30000
            });
            await page.waitForTimeout(humanDelay(8000, 10000));
            const currentUrl = new URL(page.url());
            const bodyText = await page.locator('body').innerText().catch(() => '');
            return classifyDirectLiveState({
                username,
                currentPath: currentUrl.pathname,
                title: await page.title(),
                bodyText,
                successfulStreamResponse
            });
        } catch (error) {
            return { status: 'technical_error', reason: error.message };
        } finally {
            page.off('response', responseHandler);
        }
    }

    let browser;
    try {
        try {
            fs.accessSync(chromium.executablePath(), fs.constants.X_OK);
        } catch (error) {
            process.stdout.write(JSON.stringify({
                channel: 'stderr',
                dependencyMissing: true,
                username,
                message: `Playwright Chromium unavailable: ${error.message}`,
                timestamp: new Date().toISOString()
            }));
            return;
        }

        browser = await chromium.launch({ headless: true });
        const context = await browser.newContext({
            userAgent: 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
            viewport: { width: 1920, height: 1080 }
        });
        const page = await context.newPage();

        await page.goto(`https://www.tiktok.com/@${username}`, {
            waitUntil: 'domcontentloaded',
            timeout: 30000
        });

        const bannerClosed = await closeDSGVOBanner(page);
        const pageReady = await waitForPageReady(page);

        if (process.env.DEBUG === '1') {
            await page.screenshot({
                path: `/tmp/tiktok-${username}-v2.png`,
                fullPage: true
            });
        }

        const liveResult = await detectLiveStatus(page, username);
        const directResult = await inspectDirectLiveState(page, username);

        process.stdout.write(JSON.stringify({
            username,
            bannerClosed,
            pageReady,
            liveResult,
            directResult
        }));
    } catch (error) {
        process.stdout.write(JSON.stringify({
            channel: 'stderr',
            technicalError: true,
            username,
            message: error.message,
            timestamp: new Date().toISOString()
        }));
    } finally {
        if (browser) {
            await browser.close();
        }
    }
})().catch(error => {
    process.stdout.write(JSON.stringify({
        channel: 'stderr',
        technicalError: true,
        message: error.message,
        timestamp: new Date().toISOString()
    }));
});
JS

my $input = @*ARGS[0] // '';
if $input eq '' {
    note 'Usage: node tiktok-check-profile.js <username>';
    exit 64;
}

my $process = run 'node', '-e', $bridge, $input, :out, :err;
my $stdout = $process.out.slurp;
my $stderr = $process.err.slurp;
my $exitcode = $process.exitcode;

if $stdout.trim eq '' {
    note $stderr if $stderr.trim ne '';
    exit 2;
}

my $data;
try {
    $data = from-json($stdout);
    CATCH {
        default {
            note $stderr if $stderr.trim ne '';
            note 'Unable to read browser-check result.';
            exit 2;
        }
    }
}

if $data<usage> {
    note 'Usage: node tiktok-check-profile.js <username>';
    note $data<message> if $data<message>;
    exit 64;
}

if $data<dependencyMissing> {
    say to-json({
        error     => True,
        status    => 'dependency_missing',
        method    => 'playwright_enhanced',
        message   => $data<message>,
        timestamp => $data<timestamp>
    }, :pretty);
    exit 2;
}

if $data<technicalError> {
    note to-json({
        username             => $data<username>,
        isLive               => False,
        status               => 'technical_error',
        detectionMethod      => 'error',
        isAgeRestricted      => False,
        ageRestrictionReason => Nil,
        indicators           => {},
        error                => $data<message>,
        timestamp            => $data<timestamp>,
        version              => 2
    }, :pretty);
    exit 2;
}

my $direct = $data<directResult>;
my $live = $data<liveResult>;
my $status = $direct<status> eq 'restricted'
    ?? 'restricted'
    !! (($live<isLive> || $direct<status> eq 'live')
        ?? 'live'
        !! $direct<status>);

my $result = {
    username             => $data<username>,
    status               => $status,
    isLive               => $status eq 'live' || $status eq 'restricted',
    detectionMethod      => $direct<status> eq 'restricted'
        ?? 'account-live-restricted'
        !! $live<detectionMethod>,
    isAgeRestricted      => $status eq 'restricted',
    ageRestrictionReason => $status eq 'restricted' ?? $direct<reason> !! Nil,
    indicators           => $live<indicators>,
    bannerClosed         => $data<bannerClosed>,
    pageFullyLoaded      => $data<pageReady>,
    timestamp            => DateTime.now.utc.strftime('%Y-%m-%dT%H:%M:%S.%3fZ'),
    version              => '2.1'
};

say to-json($result, :pretty);

exit 0 if $status eq 'live';
exit 1 if $status eq 'offline' || $status eq 'restricted';
exit 2;
