#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "f6c073e8b82024175504d1eb028b307b443441997e48aef761279b67daf176dc", "source_sha256": "936c6e8c471f328a11317781bf628366871738b72e1e4ece900691507231dd15", "target_language": "shell"}
# tiktok-get-stream.js — portiert nach shell
# Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live/scripts/tiktok-get-stream.js
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

error_file=$(mktemp)
trap 'rm -f "$error_file"' EXIT

if username=$(node - "$@" 2>"$error_file" <<'NODE'
const { normalizeUsername } = require('./tiktok-common');

try {
    process.stdout.write(normalizeUsername(process.argv[2]));
} catch (error) {
    console.error(error.message);
    process.exit(1);
}
NODE
); then
    :
else
    printf '%s\n' 'Usage: node tiktok-get-stream.js <username>' >&2
    cat "$error_file" >&2
    exit 64
fi

set +e
preflight=$(node - "$username" <<'NODE'
const {
    enforceLoadLimit,
    forcedOffline
} = require('./tiktok-common');

enforceLoadLimit('playwright_network_basic');
process.stdout.write(forcedOffline('playwright_network_basic', process.argv[2]) ? 'offline' : 'online');
NODE
)
preflight_status=$?
set -e

if (( preflight_status != 0 )); then
    exit "$preflight_status"
fi

if [[ "$preflight" == "offline" ]]; then
    exit 1
fi

json_output=false
for argument in "$@"; do
    if [[ "$argument" == "--json" ]]; then
        json_output=true
        break
    fi
done

node - "$username" "$json_output" <<'NODE'
const { chromium } = require('playwright');
const fs = require('fs');
const {
    isSuccessfulStreamResponse,
    qualityKeyFromUrl
} = require('./tiktok-common');

const username = process.argv[2];
const jsonOutput = process.argv[3] === 'true';

async function getStreamUrl(username) {
    try {
        fs.accessSync(chromium.executablePath(), fs.constants.X_OK);
    } catch (error) {
        console.error(JSON.stringify({
            error: true,
            status: 'dependency_missing',
            method: 'playwright_network_basic',
            message: `Playwright Chromium unavailable: ${error.message}`,
            timestamp: new Date().toISOString()
        }));
        process.exit(2);
    }

    const browser = await chromium.launch({ headless: true });
    const context = await browser.newContext({
        userAgent: 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36'
    });
    const page = await context.newPage();

    const flvUrls = [];
    const maxCollectedUrls = 100;

    // Monitor network traffic for FLV streams.
    page.on('response', response => {
        const url = response.url();
        if (
            flvUrls.length < maxCollectedUrls &&
            isSuccessfulStreamResponse(response.status(), url)
        ) {
            flvUrls.push({
                url,
                status: response.status(),
                timestamp: new Date().toISOString()
            });
        }
    });

    try {
        // Navigate to the live page.
        await page.goto(`https://www.tiktok.com/@${username}/live`, {
            waitUntil: 'load',
            timeout: 60000
        });

        // Wait for potential consent dialogs.
        await page.waitForTimeout(3000);

        // Accept cookies if the button is present.
        const acceptButton = await page.$('button[data-e2e="cookie-banner-accept"]');
        if (acceptButton) {
            await acceptButton.click();
            await page.waitForTimeout(1000);
        }

        // Wait for the stream to load.
        await page.waitForTimeout(8000);

        // Try to trigger video playback if needed.
        const video = await page.$('video');
        if (video) {
            await video.evaluate(v => v.play()).catch(() => {});
            await page.waitForTimeout(3000);
        }

        if (flvUrls.length > 0) {
            // Deduplicate URLs.
            const uniqueUrls = [...new Map(flvUrls.map(item => [item.url, item])).values()];

            // Sort by the quality indicator, if present in the URL.
            uniqueUrls.sort((a, b) => {
                const getQuality = url => {
                    const match = url.match(/(\d+)p/);
                    return match ? parseInt(match[1]) : 0;
                };
                return getQuality(b.url) - getQuality(a.url);
            });

            const result = {
                success: true,
                status: 'live',
                method: 'playwright',
                username,
                isLive: true,
                streamCount: uniqueUrls.length,
                // Keep the full signed URL; TikTok stream URLs need their query string.
                streams: uniqueUrls.slice(0, 10).map(item => ({
                    ...item,
                    quality: qualityKeyFromUrl(item.url)
                })),
                url: uniqueUrls[0].url,
                timestamp: new Date().toISOString()
            };
            console.log(jsonOutput ? JSON.stringify(result) : result.url);
            return 0;
        }

        console.error(JSON.stringify({
            success: false,
            status: 'offline',
            method: 'playwright',
            username,
            isLive: false,
            error: 'No stream URLs found - user may not be live',
            timestamp: new Date().toISOString()
        }));
        return 1;
    } catch (error) {
        console.error(JSON.stringify({
            error: true,
            status: 'technical_error',
            method: 'playwright',
            message: error.message,
            timestamp: new Date().toISOString()
        }));
        return 2;
    } finally {
        await browser.close();
    }
}

getStreamUrl(username).then(code => process.exit(code));
NODE
