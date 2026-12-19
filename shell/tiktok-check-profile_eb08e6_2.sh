#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "18136de3573aa3669dae68d3f6f2d5b733178adec1f62fbd9493d393d8a8b1e3", "source_sha256": "eb08e6ac444b7c9611c2c56d0b5b99c5f3d6c627dce5fb23dd375d732ee39a65", "target_language": "shell"}
# tiktok-check-profile.js — portiert nach shell
# Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/tiktok-check-profile.js
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# Enhanced TikTok LIVE status checker (Bash port of tiktok-check-profile.js)
# Uses Playwright via CLI to check live status of a TikTok profile.
# Returns JSON output and exit codes:
#   0 = live
#   1 = offline or restricted
#   2 = technical_error or dependency_missing

# --- Argument handling ---
if [[ $# -lt 1 ]]; then
    echo 'Usage: tiktok-check-profile.sh <username>' >&2
    exit 64
fi

USERNAME="$1"

# Normalize username (remove leading @ if present)
USERNAME="${USERNAME#@}"

# --- Dependency check ---
if ! command -v playwright &>/dev/null; then
    echo '{"error":true,"status":"dependency_missing","method":"playwright_enhanced","message":"Playwright CLI not found","timestamp":"'"$(date -Iseconds)"'"}' >&2
    exit 2
fi

# --- Helper functions ---

human_delay() {
    local min=${1:-2000}
    local max=${2:-4000}
    echo $(( (RANDOM % (max - min + 1)) + min ))
}

# Run Playwright script and capture JSON output
run_playwright() {
    local script="$1"
    node -e "$script"
}

# --- Main logic ---

# Build the Playwright script inline (to avoid external file dependencies)
PLAYWRIGHT_SCRIPT='
const { chromium } = require("playwright");
const fs = require("fs");

// --- Helper functions from tiktok-common (simplified inline) ---

function normalizeUsername(username) {
    if (!username || typeof username !== "string") {
        throw new Error("Invalid username");
    }
    return username.trim().replace(/^@/, "");
}

function enforceLoadLimit(method) {
    // No-op in this port; original enforces rate limiting
}

function isSuccessfulStreamResponse(status, url) {
    return status === 200 && url.includes(".flv") && url.includes("tiktokcdn");
}

function classifyDirectLiveState({ username, currentPath, title, bodyText, successfulStreamResponse }) {
    // /@username/live path
    if (currentPath === "/" + username + "/live") {
        if (successfulStreamResponse) {
            return { status: "live" };
        }
        if (bodyText.includes("Age restricted") || bodyText.includes("age-restricted") || title.includes("Age restricted")) {
            return { status: "restricted", reason: "age_restricted" };
        }
        if (bodyText.includes("This account is restricted") || bodyText.includes("Account is restricted")) {
            return { status: "restricted", reason: "account_restricted" };
        }
        if (bodyText.includes("This profile is private") || bodyText.includes("Private profile")) {
            return { status: "restricted", reason: "private_profile" };
        }
        if (bodyText.includes("Video is not available") || bodyText.includes("Video unavailable")) {
            return { status: "offline" };
        }
        return { status: "live" };
    }
    // Profile page (not /live)
    if (currentPath === "/" + username || currentPath === "/" + username + "/") {
        return { status: "offline" };
    }
    // Error cases
    if (currentPath.includes("/login") || bodyText.includes("Log in")) {
        return { status: "restricted", reason: "login_required" };
    }
    return { status: "technical_error", reason: "unexpected_path" };
}

// Live link selectors for exact username match
function liveHrefSelectors(username) {
    return [
        "a[href=\"/@" + username + "/live\"]",
        "a[href=\"/@" + username + "/live?is_from_webapp=1&sender_device=pc\"]",
        "a[href=\"/@" + username + "/live?web_id=\"]"
    ];
}

// --- Main logic ---

async function closeDSGVOBanner(page) {
    const selectors = [
        "button:has-text(\"Verstanden\")",
        "[data-e2e=\"cookie-banner-accept\"]",
        "button:has-text(\"Accept\")",
        "button:has-text(\"Akzeptieren\")",
        "button:has-text(\"Alle akzeptieren\")",
        "button:has-text(\"Allow all\")",
        "button:has-text(\"Accept all\")",
        "button.TUXButton:has-text(\"Accept\")",
        "[data-testid=\"cookie-policy-banner-accept\"]"
    ];

    for (const selector of selectors) {
        try {
            const btn = await page.$(selector);
            if (btn) {
                await btn.click();
                await page.waitForTimeout(Math.floor(Math.random() * 1000) + 1000);
                return true;
            }
        } catch (e) { /* ignore */ }
    }
    return false;
}

async function waitForPageReady(page) {
    await page.waitForTimeout(Math.floor(Math.random() * 1000) + 2000);

    let pageReady = false;
    try {
        await page.waitForSelector("text=\"Erneute Veröffentlichungen\"", { state: "visible", timeout: 25000 });
        pageReady = true;
    } catch (e) {
        try {
            await page.waitForSelector("text=\"Reposts\"", { state: "visible", timeout: 5000 });
            pageReady = true;
        } catch (e2) {
            try {
                await page.waitForLoadState("networkidle", { timeout: 10000 });
            } catch (e3) { /* ignore */ }
        }
    }

    await page.waitForTimeout(Math.floor(Math.random() * 1000) + 2000);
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
    let detectionMethod = "none";

    const liveHrefSelectors = [
        "a[href=\"/@" + username + "/live\"]",
        "a[href=\"/@" + username + "/live?is_from_webapp=1&sender_device=pc\"]",
        "a[href=\"/@" + username + "/live?web_id=\"]"
    ];

    // Priority 1: LIVE icon inside exact account live link
    try {
        const liveLink = page.locator(liveHrefSelectors.join(",")).first();
        const liveIconVisible = await liveLink.locator('[data-e2e="live-icon"], [class*="LiveBadge"], [class*="live-indicator"]').first().isVisible().catch(() => false);
        if (liveIconVisible) {
            indicators.liveIcon = true;
            detectionMethod = "live-icon";
            return { isLive: true, detectionMethod, indicators };
        }
    } catch (e) { /* ignore */ }

    // Priority 2: LIVE badge inside exact account live link
    try {
        const liveLink = page.locator(liveHrefSelectors.join(",")).first();
        const liveBadge = liveLink.locator("text=/^LIVE$/i").first();
        const liveBadgeVisible = await liveBadge.isVisible().catch(() => false);
        if (liveBadgeVisible) {
            indicators.liveBadge = true;
            detectionMethod = "live-badge";
            return { isLive: true, detectionMethod, indicators };
        }
    } catch (e) { /* ignore */ }

    // Priority 3: Live red border around avatar
    try {
        const profileSelectors = [
            "[data-e2e=\"user-page\"] img[data-e2e=\"avatar\"]",
            "[data-e2e=\"user-page\"] div[data-e2e=\"profile-avatar\"] img",
            "main header img[data-e2e=\"avatar\"]",
            "main header [class*=\"avatar\"] img"
        ];

        for (const selector of profileSelectors) {
            const profileImg = await page.$(selector);
            if (!profileImg) continue;

            const styles = await profileImg.evaluate(el => {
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
            });

            const allColors = [
                styles.borderColor,
                styles.outlineColor,
                styles.parentBorderColor,
                styles.grandParentBorderColor
            ];
            const allShadows = [
                styles.boxShadow,
                styles.parentBoxShadow,
                styles.grandParentBoxShadow
            ];

            const isRed = (color) => {
                if (!color || color === "none") return false;
                return color.includes("255") || color.includes("red") ||
                       color.includes("rgb(254") || color.includes("fe2c55") ||
                       color.includes("#fe2c") || color.includes("rgb(255, 0") ||
                       color.includes("rgb(255, 44");
            };

            if (allColors.some(isRed) || allShadows.some(s => s && isRed(s))) {
                indicators.liveBorder = true;
                detectionMethod = "live-border";
                return { isLive: true, detectionMethod, indicators };
            }
        }
    } catch (e) { /* ignore */ }

    // Priority 4: Live indicator inside exact account link
    try {
        const liveLink = page.locator(liveHrefSelectors.join(",")).first();
        const liveIndicatorVisible = await liveLink.locator('[class*="live-indicator"], div[class*="LiveBadge"]').first().isVisible().catch(() => false);
        if (liveIndicatorVisible) {
            indicators.liveIndicator = true;
            detectionMethod = "live-indicator";
            return { isLive: true, detectionMethod, indicators };
        }
    } catch (e) { /* ignore */ }

    // Priority 5: visible exact /@username/live link
    try {
        const liveLink = page.locator(liveHrefSelectors.join(",")).first();
        if (await liveLink.isVisible().catch(() => false)) {
            indicators.liveLink = true;
            detectionMethod = "live-link";
            return { isLive: true, detectionMethod, indicators };
        }
    } catch (e) { /* ignore */ }

    return { isLive: false, detectionMethod, indicators };
}

async function inspectDirectLiveState(page, username) {
    let successfulStreamResponse = false;
    const responseHandler = response => {
        if (isSuccessfulStreamResponse(response.status(), response.url())) {
            successfulStreamResponse = true;
        }
    };
    page.on("response", responseHandler);
    try {
        await page.goto("https://www.tiktok.com/@" + username + "/live", {
            waitUntil: "domcontentloaded",
            timeout: 30000
        });
        await page.waitForTimeout(Math.floor(Math.random() * 2000) + 8000);
        const currentUrl = new URL(page.url());
        const bodyText = await page.locator("body").innerText().catch(() => "");
        return classifyDirectLiveState({
            username,
            currentPath: currentUrl.pathname,
            title: await page.title(),
            bodyText,
            successfulStreamResponse
        });
    } catch (error) {
        return { status: "technical_error", reason: error.message };
    } finally {
        page.off("response", responseHandler);
    }
}

async function checkLiveStatus(username) {
    let browser;
    try {
        fs.accessSync(chromium.executablePath(), fs.constants.X_OK);
    } catch (error) {
        console.error(JSON.stringify({
            error: true,
            status: "dependency_missing",
            method: "playwright_enhanced",
            message: "Playwright Chromium unavailable: " + error.message,
            timestamp: new Date().toISOString()
        }));
        process.exit(2);
    }
    try {
        browser = await chromium.launch({ headless: true });
        const context = await browser.newContext({
            userAgent: "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36",
            viewport: { width: 1920, height: 1080 }
        });
        const page = await context.newPage();

        await page.goto("https://www.tiktok.com/@" + username, {
            waitUntil: "domcontentloaded",
            timeout: 30000
        });

        const bannerClosed = await closeDSGVOBanner(page);
        const pageReady = await waitForPageReady(page);

        if (process.env.DEBUG === "1") {
            await page.screenshot({ path: "/tmp/tiktok-" + username + "-v2.png", fullPage: true });
        }

        const liveResult = await detectLiveStatus(page, username);
        const directResult = await inspectDirectLiveState(page, username);
        const finalStatus = directResult.status === "restricted"
            ? "restricted"
            : (
                liveResult.isLive || directResult.status === "live"
                    ? "live"
                    : directResult.status
            );

        const result = {
            username,
            status: finalStatus,
            isLive: finalStatus === "live" || finalStatus === "restricted",
            detectionMethod: directResult.status === "restricted"
                ? "account-live-restricted"
                : liveResult.detectionMethod,
            isAgeRestricted: finalStatus === "restricted",
            ageRestrictionReason: finalStatus === "restricted"
                ? directResult.reason
                : null,
            indicators: liveResult.indicators,
            bannerClosed,
            pageFullyLoaded: pageReady,
            timestamp: new Date().toISOString(),
            version: "2.1"
        };

        console.log(JSON.stringify(result, null, 2));
        return finalStatus;

    } catch (error) {
        const result = {
            username,
            isLive: false,
            status: "technical_error",
            detectionMethod: "error",
            isAgeRestricted: false,
            ageRestrictionReason: null,
            indicators: {},
            error: error.message,
            timestamp: new Date().toISOString(),
            version: 2
        };
        console.error(JSON.stringify(result, null, 2));
        return "technical_error";
    } finally {
        if (browser) {
            await browser.close();
        }
    }
}

// Normalize and run
const normalizedUsername = normalizeUsername(process.argv[2]);
enforceLoadLimit("playwright_enhanced");
checkLiveStatus(normalizedUsername).then(status => {
    if (status === "live") process.exit(0);
    if (status === "offline" || status === "restricted") process.exit(1);
    process.exit(2);
});
'

# Execute Playwright script
OUTPUT=$(run_playwright "$PLAYWRIGHT_SCRIPT" 2>&1) || {
    # If script failed, try to extract error from output
    echo "$OUTPUT" >&2
    exit 2
}

# Extract status from JSON output
STATUS=$(echo "$OUTPUT" | grep -o '"status":"[^"]*"' | head -1 | cut -d'"' -f4)

# Output raw JSON
echo "$OUTPUT"

# Exit code logic
case "$STATUS" in
    live)
        exit 0
        ;;
    offline|restricted)
        exit 1
        ;;
    *)
        exit 2
        ;;
esac
