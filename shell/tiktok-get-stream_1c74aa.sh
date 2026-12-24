#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "b986411147dce154ad9e90777e418071d30178d28823a5ac1fbe2f094f5d6ec6", "source_sha256": "1c74aa0ec785639584af8f4d4e128e120c85d9712a7fca7650c80bfc0c1fe946", "target_language": "shell"}
# tiktok-get-stream.js — portiert nach shell
# Quelle: javascript, OpenClaw@gateway1:skills/tiktok-live/scripts/tiktok-get-stream.js
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

raw_username=${1-}
if [[ -z $raw_username ]]; then
    printf '%s\n' 'Usage: node tiktok-get-stream.js <username>' >&2
    exit 1
fi

username=$raw_username
while [[ $username == @* ]]; do
    username=${username#@}
done

if [[ -z $username ]]; then
    printf '%s\n' 'Username must not be empty' >&2
    exit 1
fi

if ! node -e '
const limit = Number(process.env.TIKTOK_MAX_LOAD_PER_CPU);
if (!Number.isFinite(limit) || limit <= 0) process.exit(0);

const os = require("os");
const cpuCount = Math.max(1, os.cpus().length);
const normalizedLoad = os.loadavg()[0] / cpuCount;
if (normalizedLoad > limit) {
    console.error(`NODE_BUSY normalizedLoad=${normalizedLoad.toFixed(2)} limit=${limit}`);
    process.exit(75);
}
' ; then
    exit $?
fi

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
checker_path=$script_dir/tiktok-check-profile.js

live_status=$(node -e '
const { promisify } = require("util");
const { execFile } = require("child_process");
const execFilePromise = promisify(execFile);
const checkerPath = process.argv[1];
const username = process.argv[2];

(async () => {
    try {
        const { stdout } = await execFilePromise(process.execPath, [checkerPath, username], {
            env: process.env,
            timeout: 60000,
            maxBuffer: 1024 * 1024
        });
        const result = JSON.parse(stdout);
        process.stdout.write(result.isLive === true ? "true" : "false");
    } catch (error) {
        const output = error.stdout || error.stderr;
        if (output) {
            try {
                const result = JSON.parse(output);
                process.stdout.write(result.isLive === true ? "true" : "false");
                return;
            } catch (parseError) {
                // Kein verwertbares JSON.
            }
        }
        process.stdout.write("false");
    }
})().catch(() => process.stdout.write("false"));
' "$checker_path" "$username")

if [[ $live_status != true ]]; then
    node -e '
const username = process.argv[1];
console.error(JSON.stringify({
    username,
    isLive: false,
    error: "User is not currently live.",
    timestamp: new Date().toISOString()
}));
' "$username"
    exit 1
fi

if node - "$username" <<'NODE'
const { chromium } = require("playwright");
const username = process.argv[2];

async function getStreamUrl() {
    let browser;
    const flvUrls = [];

    try {
        browser = await chromium.launch({ headless: true });
        const context = await browser.newContext({
            userAgent: "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36"
        });
        const page = await context.newPage();

        // Monitor network traffic for FLV streams.
        page.on("request", request => {
            const url = request.url();
            if (url.includes(".flv") || url.includes("pull-flv")) {
                flvUrls.push({
                    url,
                    type: request.resourceType(),
                    timestamp: new Date().toISOString()
                });
            }
        });

        // Navigate to the live page.
        await page.goto(`https://www.tiktok.com/@${username}/live`, {
            waitUntil: "load",
            timeout: 60000
        });

        // Wait for potential DSGVO/consent dialogs.
        await page.waitForTimeout(3000);

        // Accept cookies if present.
        const acceptButton = await page.$('button[data-e2e="cookie-banner-accept"]');
        if (acceptButton) {
            await acceptButton.click();
            await page.waitForTimeout(1000);
        }

        // Wait for the stream to load (typically 5–10 seconds).
        await page.waitForTimeout(8000);
        // Allow additional time for FLV network requests to be captured.
        await page.waitForTimeout(10000);

        // Try to trigger video playback if needed.
        const video = await page.$("video");
        if (video) {
            await video.evaluate(v => v.play()).catch(() => {});
            await page.waitForTimeout(3000);
        }

        await browser.close();
        browser = undefined;

        if (flvUrls.length > 0) {
            // Deduplicate URLs.
            const uniqueUrls = [...new Map(flvUrls.map(item => [item.url, item])).values()];

            // Sort by quality indicator if present in the URL.
            uniqueUrls.sort((a, b) => {
                const getQuality = url => {
                    const suffixRanks = [
                        ["_origin.", 600], ["_uhd_60.", 550], ["_uhd.", 540],
                        ["_hd_60.", 500], ["_hd.", 450], ["_sd.", 350], ["_ld.", 250]
                    ];
                    for (const [suffix, rank] of suffixRanks) {
                        if (url.includes(suffix)) return rank;
                    }
                    const match = url.match(/(\d+)p/);
                    return match ? parseInt(match[1]) : 0;
                };
                return getQuality(b.url) - getQuality(a.url);
            });

            console.log(JSON.stringify({
                username,
                isLive: true,
                streamCount: uniqueUrls.length,
                streams: uniqueUrls,
                vlcCommand: `vlc "${uniqueUrls[0].url}"`,
                timestamp: new Date().toISOString()
            }, null, 2));
            return true;
        }

        console.error(JSON.stringify({
            username,
            isLive: false,
            error: "No stream URLs found - user may not be live",
            timestamp: new Date().toISOString()
        }));
        return false;
    } catch (error) {
        if (browser) {
            try {
                await browser.close();
            } catch (_) {
                // Ignore errors while closing the browser.
            }
        }
        console.error(JSON.stringify({
            error: true,
            message: error.message,
            timestamp: new Date().toISOString()
        }));
        return false;
    }
}

getStreamUrl()
    .then(success => process.exit(success ? 0 : 1))
    .catch(error => {
        console.error(JSON.stringify({
            error: true,
            message: error.message,
            timestamp: new Date().toISOString()
        }));
        process.exit(1);
    });
NODE
then
    exit 0
else
    exit 1
fi
