#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "2de7d64d9673b6f8a64007e362cb3d1cba2e83ae694405c92871f1550a88fa37", "source_sha256": "e4fcb95b6aa05b8fa419b7ed085317debab4e29b8cfb62a4d3ab8ec952610874", "target_language": "shell"}
# tiktok-get-stream.js — portiert nach shell
# Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/tiktok-get-stream.js
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
WORK_DIR="$(mktemp -d)"
trap 'rm -rf -- "$WORK_DIR"' EXIT

HELPER="$WORK_DIR/helper.js"

cat >"$HELPER" <<'NODE'
'use strict';

const fs = require('fs');
const { chromium } = require('playwright');
const {
    classifyFinalFailure,
    enforceLoadLimit,
    exitCodeForResult,
    forcedOffline,
    isSuccessfulStreamResponse,
    normalizeExtractorResult,
    normalizeUsername,
    qualityKeyFromUrl
} = require('./tiktok-common');

function output(value) {
    process.stdout.write(JSON.stringify(value));
}

function humanDelay(min = 2000, max = 4000) {
    return Math.floor(Math.random() * (max - min + 1)) + min;
}

// DSGVO- und Login-Pop-ups schließen.
async function handlePopups(page) {
    let closed = false;

    // DSGVO
    const dsgvoSelectors = [
        'button:has-text("Verstanden")', '[data-e2e="cookie-banner-accept"]',
        'button:has-text("Accept")', 'button:has-text("Akzeptieren")',
        'button:has-text("Alle akzeptieren")', 'button:has-text("Allow all")',
        'button:has-text("Accept all")', '[data-testid="cookie-policy-banner-accept"]'
    ];

    for (const sel of dsgvoSelectors) {
        try {
            const btn = await page.waitForSelector(sel, { state: 'visible', timeout: 3000 });
            if (btn) {
                await btn.click();
                await page.waitForTimeout(humanDelay(1000, 2000));
                closed = true;
                break;
            }
        } catch (e) { /* weiter */ }
    }

    // Login-Pop-up 1: „Bei TikTok anmelden“ → X-Schaltfläche
    try {
        const loginText = await page.$('text="Bei TikTok anmelden"');
        if (loginText) {
            const closeBtn = await page.$(
                'div[role="dialog"] [aria-label="Close"], div[role="dialog"] button[aria-label="Schließen"], div[role="dialog"] svg'
            );
            if (closeBtn) {
                await closeBtn.click();
                await page.waitForTimeout(humanDelay(1000, 2000));
                closed = true;
            }
        }
    } catch (e) { /* nicht vorhanden */ }

    // Login-Pop-up 2: „Jetzt nicht“-Schaltfläche
    try {
        const skipBtn = await page.$('button:has-text("Jetzt nicht"), button:has-text("Not now")');
        if (skipBtn) {
            await skipBtn.click();
            await page.waitForTimeout(humanDelay(1000, 2000));
            closed = true;
        }
    } catch (e) { /* nicht vorhanden */ }

    return closed;
}

// Prüfen, ob der Stream eingeschränkt ist.
async function checkRestrictions(page) {
    const restrictionTexts = [
        'text="Bei TikTok anmelden"',
        'text=/Dieses LIVE enthält Themen/',
        'text="Melde dich an für das vollständige Erlebnis"',
        'text=/Melde dich an für das volle/',
        'text="Log in to TikTok"',
        'text=/mature content/',
        'text=/age-restricted/'
    ];

    for (const sel of restrictionTexts) {
        try {
            const el = await page.$(sel);
            if (el && await el.isVisible()) {
                return {
                    restricted: true,
                    reason: sel.replace('text=', '').replace(/[/"]/g, '')
                };
            }
        } catch (e) { /* weiter */ }
    }

    return { restricted: false, reason: null };
}

async function extractWithPlaywright(username, qualityPreference) {
    let browser;

    try {
        const executable = chromium.executablePath();
        fs.accessSync(executable, fs.constants.X_OK);
    } catch (error) {
        return {
            success: false,
            method: 'playwright',
            status: 'dependency_missing',
            error: `Playwright Chromium unavailable: ${error.message}`
        };
    }

    try {
        browser = await chromium.launch({
            headless: true,
            args: ['--no-sandbox', '--disable-setuid-sandbox', '--disable-gpu', '--disable-dev-shm-usage']
        });

        const context = await browser.newContext({
            userAgent: 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
            viewport: { width: 1920, height: 1080 }
        });
        const page = await context.newPage();

        // FLV-URLs vor der Navigation über einen Event-Listener sammeln.
        const collectedUrls = [];
        page.on('response', response => {
            const url = response.url();
            if (collectedUrls.length < 100 && isSuccessfulStreamResponse(response.status(), url)) {
                collectedUrls.push({
                    url,
                    status: response.status(),
                    timestamp: new Date().toISOString()
                });
            }
        });

        // Direkt zu /live navigieren.
        await page.goto(`https://www.tiktok.com/@${username}/live`, {
            waitUntil: 'domcontentloaded',
            timeout: 30000
        });

        await handlePopups(page);
        await page.waitForTimeout(humanDelay(3000, 5000));
        try {
            await page.waitForLoadState('networkidle', { timeout: 10000 });
        } catch (e) { /* in Ordnung */ }

        const restrictions = await checkRestrictions(page);
        if (restrictions.restricted) {
            console.error(`Playwright: Stream restricted - ${restrictions.reason}`);
            return {
                success: false,
                method: 'playwright',
                status: 'restricted',
                restricted: true,
                reason: restrictions.reason
            };
        }

        // Falls erforderlich versuchen, das Video abzuspielen.
        try {
            const video = await page.$('video');
            if (video) await video.evaluate(v => v.play()).catch(() => {});
        } catch (e) { /* in Ordnung */ }

        await page.waitForTimeout(humanDelay(8000, 12000));
        await handlePopups(page);
        await page.waitForTimeout(humanDelay(3000, 5000));

        const restrictions2 = await checkRestrictions(page);
        if (restrictions2.restricted) {
            console.error(`Playwright: Stream became restricted after wait - ${restrictions2.reason}`);
            return {
                success: false,
                method: 'playwright',
                status: 'restricted',
                restricted: true,
                reason: restrictions2.reason
            };
        }

        if (collectedUrls.length === 0) {
            console.error('Playwright: No FLV URLs captured via network monitoring.');
            return {
                success: false,
                method: 'playwright',
                status: 'offline',
                restricted: false,
                reason: 'No FLV URLs found'
            };
        }

        const uniqueUrls = [
            ...new Map(collectedUrls.map(item => [item.url.split('?')[0], item])).values()
        ];

        const qualityOrder = {
            original: ['_origin.flv', '_uhd_60.flv', '_hd_60.flv', '_hd.flv', '_sd.flv', '_ld.flv'],
            '1080p60': ['_uhd_60.flv', '_hd_60.flv', '_hd.flv', '_sd.flv', '_ld.flv'],
            '720p60': ['_hd_60.flv', '_hd.flv', '_sd.flv', '_ld.flv'],
            '720p': ['_hd.flv', '_sd.flv', '_ld.flv'],
            '540p': ['_sd.flv', '_ld.flv'],
            '360p': ['_ld.flv'],
            auto: ['_origin.flv', '_uhd_60.flv', '_hd_60.flv', '_hd.flv', '_sd.flv', '_ld.flv']
        }[qualityPreference];

        let bestUrl = null;
        for (const suffix of qualityOrder) {
            bestUrl = uniqueUrls.find(item => item.url.includes(suffix));
            if (bestUrl) break;
        }

        if (!bestUrl && (qualityPreference === 'auto' || qualityPreference === 'original')) {
            bestUrl = uniqueUrls[0];
        }

        if (!bestUrl) {
            return {
                success: false,
                method: 'playwright',
                status: 'quality_unavailable',
                reason: `Requested quality ${qualityPreference} was not captured in this fresh browser session`
            };
        }

        return {
            success: true,
            status: 'live',
            method: 'playwright',
            username,
            url: bestUrl.url,
            quality: qualityPreference,
            allUrls: uniqueUrls.map(item => ({
                url: item.url,
                quality: qualityKeyFromUrl(item.url)
            })),
            allUrlsCount: uniqueUrls.length,
            timestamp: new Date().toISOString()
        };
    } catch (error) {
        console.error(`Playwright error: ${error.message}`);
        return {
            success: false,
            method: 'playwright',
            status: 'technical_error',
            error: error.message
        };
    } finally {
        if (browser) await browser.close();
    }
}

async function main() {
    const [mode, ...args] = process.argv.slice(2);

    if (mode === 'init') {
        let username;
        try {
            username = normalizeUsername(args[0]);
        } catch (error) {
            console.error(error.message);
            process.exitCode = 64;
            return;
        }

        enforceLoadLimit('playwright_streamlink_ytdlp');
        if (forcedOffline('playwright_streamlink_ytdlp', username)) {
            process.exitCode = 1;
            return;
        }

        process.stdout.write(username);
        return;
    }

    if (mode === 'playwright') {
        output(await extractWithPlaywright(args[0], args[1]));
        return;
    }

    if (mode === 'parse-fallback') {
        const [method, username, codeText, stdoutPath, stderrPath] = args;
        const code = Number(codeText);
        const stdout = fs.readFileSync(stdoutPath, 'utf8').trim();
        const stderr = fs.readFileSync(stderrPath, 'utf8').trim();

        for (const text of [stdout, stderr]) {
            if (!text) continue;
            try {
                const value = JSON.parse(text);
                if (value && typeof value === 'object') {
                    output(normalizeExtractorResult(value, method, username));
                    return;
                }
            } catch (error) { /* nächsten Kanal versuchen */ }
        }

        output(normalizeExtractorResult({
            success: false,
            status: code === 75 ? 'overloaded' : 'technical_error',
            method,
            username,
            message: stderr || `fallback exited ${code}`
        }, method, username));
        return;
    }

    if (mode === 'field') {
        const [file, field] = args;
        const value = JSON.parse(fs.readFileSync(file, 'utf8'));
        const found = value[field];
        if (found !== undefined && found !== null) process.stdout.write(String(found));
        return;
    }

    if (mode === 'final') {
        const [username, playwrightPath, streamlinkPath, ytdlpPath, timestamp] = args;
        const pwResult = JSON.parse(fs.readFileSync(playwrightPath, 'utf8'));
        const slResult = JSON.parse(fs.readFileSync(streamlinkPath, 'utf8'));
        const ytResult = JSON.parse(fs.readFileSync(ytdlpPath, 'utf8'));
        const status = classifyFinalFailure([pwResult, slResult, ytResult]);

        output({
            success: false,
            status,
            username,
            message: 'All extraction methods failed (Playwright, streamlink, yt-dlp).',
            playwrightReason: pwResult.reason || pwResult.error,
            streamlinkReason: slResult.message || slResult.error,
            ytdlpReason: ytResult.message || ytResult.error,
            timestamp
        });
        return;
    }

    if (mode === 'print') {
        const [file, jsonFlag] = args;
        const result = JSON.parse(fs.readFileSync(file, 'utf8'));
        if (jsonFlag === 'true') {
            process.stdout.write(`${JSON.stringify(result, null, 2)}\n`);
        } else if (result.success) {
            process.stdout.write(`${result.url}\n`);
        } else {
            console.error(result.message);
        }
        return;
    }

    if (mode === 'exit-code') {
        const result = JSON.parse(fs.readFileSync(args[0], 'utf8'));
        process.stdout.write(String(exitCodeForResult(result)));
        return;
    }

    throw new Error(`Unknown helper mode: ${mode}`);
}

main().catch(error => {
    console.error('Unhandled error:', error.message);
    process.exitCode = 2;
});
NODE

# Usage und Argumente prüfen.
if (($# < 1)); then
    printf '%s\n' 'Usage: bash tiktok-get-stream.sh <username> [quality: original|1080p60|720p60|720p|540p|360p|auto] [--json]' >&2
    exit 1
fi

if ! CLI_USERNAME="$(node "$HELPER" init "$1")"; then
    status=$?
    exit "$status"
fi

CLI_QUALITY=auto
CLI_JSON=false
for argument in "${@:2}"; do
    if [[ "$argument" == --json ]]; then
        CLI_JSON=true
    elif [[ "$argument" != --* && "$CLI_QUALITY" == auto ]]; then
        CLI_QUALITY="$argument"
    fi
done

case "$CLI_QUALITY" in
    original|1080p60|720p60|720p|540p|360p|auto) ;;
    *)
        printf '%s\n' 'Invalid quality; expected original, 1080p60, 720p60, 720p, 540p, 360p, or auto' >&2
        exit 64
        ;;
esac

TIMESTAMP="$(node -e 'process.stdout.write(new Date().toISOString())')"
PW_RESULT="$WORK_DIR/playwright.json"
SL_RESULT="$WORK_DIR/streamlink.json"
YT_RESULT="$WORK_DIR/ytdlp.json"
FINAL_RESULT="$WORK_DIR/final.json"

printf '[1/3] Trying Playwright for @%s...\n' "$CLI_USERNAME" >&2
node "$HELPER" playwright "$CLI_USERNAME" "$CLI_QUALITY" >"$PW_RESULT"

pw_success="$(node "$HELPER" field "$PW_RESULT" success)"
pw_status="$(node "$HELPER" field "$PW_RESULT" status)"
if [[ "$pw_success" == true ]]; then
    node -e '
        const fs = require("fs");
        const file = process.argv[1];
        const result = JSON.parse(fs.readFileSync(file, "utf8"));
        result.timestamp = process.argv[2];
        fs.writeFileSync(file, JSON.stringify(result));
    ' "$PW_RESULT" "$TIMESTAMP"
    cp -- "$PW_RESULT" "$FINAL_RESULT"
else
    if [[ "$pw_status" == restricted || "$pw_status" == overloaded ]]; then
        cp -- "$PW_RESULT" "$FINAL_RESULT"
    else
        pw_reason="$(node "$HELPER" field "$PW_RESULT" reason)"
        [[ -n "$pw_reason" ]] || pw_reason="$(node "$HELPER" field "$PW_RESULT" error)"
        [[ -n "$pw_reason" ]] || pw_reason=failed
        printf 'Playwright result: %s\n' "$pw_reason" >&2

        printf '[2/3] Trying streamlink for @%s (quality: %s)...\n' "$CLI_USERNAME" "$CLI_QUALITY" >&2
        SL_STDOUT="$WORK_DIR/streamlink.stdout"
        SL_STDERR="$WORK_DIR/streamlink.stderr"
        : >"$SL_STDOUT"
        : >"$SL_STDERR"

        set +e
        timeout --signal=TERM --kill-after=3s 45s \
            bash "$SCRIPT_DIR/extraction-methods/extract-tiktok-streamlink.sh" \
            "$CLI_USERNAME" "$CLI_QUALITY" --json \
            >"$SL_STDOUT" 2>"$SL_STDERR"
        sl_code=$?
        set -e

        if (( $(wc -c <"$SL_STDOUT") > 1048576 || $(wc -c <"$SL_STDERR") > 1048576 )); then
            printf '%s' '{"success":false,"status":"technical_error","method":"streamlink","username":"","message":"fallback output exceeded limit"}' >"$SL_RESULT"
            node -e '
                const fs = require("fs");
                const f = process.argv[1];
                const v = JSON.parse(fs.readFileSync(f, "utf8"));
                v.username = process.argv[2];
                fs.writeFileSync(f, JSON.stringify(v));
            ' "$SL_RESULT" "$CLI_USERNAME"
        else
            if (( sl_code == 124 || sl_code == 137 )); then
                printf '\nfallback timeout' >>"$SL_STDERR"
                sl_code=2
            fi
            node "$HELPER" parse-fallback streamlink "$CLI_USERNAME" "$sl_code" "$SL_STDOUT" "$SL_STDERR" >"$SL_RESULT"
        fi

        sl_success="$(node "$HELPER" field "$SL_RESULT" success)"
        sl_status="$(node "$HELPER" field "$SL_RESULT" status)"
        if [[ "$sl_success" == true ]]; then
            cp -- "$SL_RESULT" "$FINAL_RESULT"
        elif [[ "$sl_status" == restricted || "$sl_status" == overloaded ]]; then
            cp -- "$SL_RESULT" "$FINAL_RESULT"
        else
            sl_message="$(node "$HELPER" field "$SL_RESULT" message)"
            [[ -n "$sl_message" ]] || sl_message="$(node "$HELPER" field "$SL_RESULT" error)"
            [[ -n "$sl_message" ]] || sl_message=failed
            printf 'Streamlink result: %s\n' "$sl_message" >&2

            printf '[3/3] Trying yt-dlp for @%s...\n' "$CLI_USERNAME" >&2
            case "$CLI_QUALITY" in
                original) yt_format='hls-origin/hls-pull/hls-uhd_60/hls-hd_60/hls-hd/hls-sd/hls-ld/flv-origin/flv-hd/flv-ld' ;;
                1080p60) yt_format='hls-uhd_60/hls-hd_60/hls-hd/hls-sd/hls-ld/flv-hd/flv-ld' ;;
                720p60) yt_format='hls-hd_60/hls-hd/hls-sd/hls-ld/flv-hd/flv-ld' ;;
                720p) yt_format='hls-hd/hls-sd/hls-ld/flv-hd/flv-sd/flv-ld' ;;
                540p) yt_format='hls-sd/hls-ld/flv-sd/flv-ld' ;;
                360p) yt_format='hls-ld/flv-ld' ;;
                auto) yt_format='hls-origin/hls-hd/hls-sd/hls-ld/hls-pull/flv-origin/flv-hd/flv-ld' ;;
            esac

            YT_STDOUT="$WORK_DIR/ytdlp.stdout"
            YT_STDERR="$WORK_DIR/ytdlp.stderr"
            : >"$YT_STDOUT"
            : >"$YT_STDERR"

            set +e
            timeout --signal=TERM --kill-after=3s 45s \
                bash "$SCRIPT_DIR/extraction-methods/extract-tiktok-yt-dlp.sh" \
                "$CLI_USERNAME" "$yt_format" --json \
                >"$YT_STDOUT" 2>"$YT_STDERR"
            yt_code=$?
            set -e

            if (( $(wc -c <"$YT_STDOUT") > 1048576 || $(wc -c <"$YT_STDERR") > 1048576 )); then
                printf '%s' '{"success":false,"status":"technical_error","method":"yt-dlp","username":"","message":"fallback output exceeded limit"}' >"$YT_RESULT"
                node -e '
                    const fs = require("fs");
                    const f = process.argv[1];
                    const v = JSON.parse(fs.readFileSync(f, "utf8"));
                    v.username = process.argv[2];
                    fs.writeFileSync(f, JSON.stringify(v));
                ' "$YT_RESULT" "$CLI_USERNAME"
            else
                if (( yt_code == 124 || yt_code == 137 )); then
                    printf '\nfallback timeout' >>"$YT_STDERR"
                    yt_code=2
                fi
                node "$HELPER" parse-fallback yt-dlp "$CLI_USERNAME" "$yt_code" "$YT_STDOUT" "$YT_STDERR" >"$YT_RESULT"
            fi

            yt_success="$(node "$HELPER" field "$YT_RESULT" success)"
            yt_status="$(node "$HELPER" field "$YT_RESULT" status)"
            if [[ "$yt_success" == true ]]; then
                cp -- "$YT_RESULT" "$FINAL_RESULT"
            elif [[ "$yt_status" == restricted || "$yt_status" == overloaded ]]; then
                cp -- "$YT_RESULT" "$FINAL_RESULT"
            else
                yt_message="$(node "$HELPER" field "$YT_RESULT" message)"
                [[ -n "$yt_message" ]] || yt_message="$(node "$HELPER" field "$YT_RESULT" error)"
                [[ -n "$yt_message" ]] || yt_message=failed
                printf 'yt-dlp result: %s\n' "$yt_message" >&2
                node "$HELPER" final "$CLI_USERNAME" "$PW_RESULT" "$SL_RESULT" "$YT_RESULT" "$TIMESTAMP" >"$FINAL_RESULT"
            fi
        fi
    fi
fi

node "$HELPER" print "$FINAL_RESULT" "$CLI_JSON"
exit_code="$(node "$HELPER" exit-code "$FINAL_RESULT")"
exit "$exit_code"
