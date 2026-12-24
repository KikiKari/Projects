#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "b2551ed72e9aec9387166f7b87adcb5d8c5eb98e48dbccfd472567566e3bd873", "source_sha256": "26a823a8fe0d3b94a8c9958ec8cf150765ddf3654a8806c9cc62eae06d9632db", "target_language": "python"}
# tiktok-check-profile.js — portiert nach python
# Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live/scripts/tiktok-check-profile.js
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

"""
Basic TikTok LIVE profile checker.

Scopes every signal to the requested account and ignores unrelated sidebar
LIVE labels. This profile-only checker does not classify restricted LIVE;
use the enhanced checker or dispatcher for that distinction.

Exit 0 = account-specific LIVE, 1 = offline, 2 = dependency/technical
failure, 75 = overloaded before Playwright startup.
"""

import asyncio
import json
import os
import sys
import traceback
from datetime import datetime, timezone

from playwright.async_api import async_playwright
from tiktok_common import enforce_load_limit, live_href_selectors, normalize_username


def timestamp():
    return datetime.now(timezone.utc).isoformat(timespec="milliseconds").replace("+00:00", "Z")


def emit_json(value, *, file=sys.stdout):
    print(json.dumps(value, ensure_ascii=False, indent=2), file=file)


async def is_visible(locator):
    try:
        return await locator.is_visible()
    except Exception:
        return False


async def check_live_status(username):
    async with async_playwright() as playwright:
        chromium = playwright.chromium
        executable_path = chromium.executable_path

        try:
            if not os.path.exists(executable_path) or not os.access(executable_path, os.X_OK):
                raise OSError(f"Chromium executable is unavailable or not executable: {executable_path}")
        except Exception as error:
            emit_json(
                {
                    "error": True,
                    "status": "dependency_missing",
                    "method": "playwright_basic",
                    "message": f"Playwright Chromium unavailable: {error}",
                    "timestamp": timestamp(),
                },
                file=sys.stderr,
            )
            raise SystemExit(2)

        browser = await chromium.launch(headless=True)
        context = await browser.new_context(
            user_agent=(
                "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
                "(KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36"
            ),
            viewport={"width": 1920, "height": 1080},
        )
        page = await context.new_page()

        try:
            # Navigate to profile
            await page.goto(
                f"https://www.tiktok.com/@{username}",
                wait_until="domcontentloaded",
                timeout=30000,
            )

            # Warte auf initialen Seitenaufbau
            await page.wait_for_timeout(2000)

            # DSGVO-Banner schließen - mehrere Varianten probieren
            # Variante 1: "Verstanden" Button (deutsch)
            verstanden_button = await page.query_selector(
                'button:has-text("Verstanden"), [data-e2e="cookie-banner-accept"], '
                'button:has-text("Accept")'
            )
            if verstanden_button:
                try:
                    await verstanden_button.click()
                except Exception:
                    pass
                await page.wait_for_timeout(1000)

            # Variante 2: Andere Cookie-Buttons
            cookie_selectors = [
                'button:has-text("Akzeptieren")',
                'button:has-text("Alle akzeptieren")',
                'button:has-text("Allow all")',
                'button:has-text("Accept all")',
                'button.TUXButton:has-text("Accept")',
                '[data-testid="cookie-policy-banner-accept"]',
            ]

            for selector in cookie_selectors:
                button = await page.query_selector(selector)
                if button:
                    try:
                        await button.click()
                    except Exception:
                        pass
                    await page.wait_for_timeout(500)
                    break

            # Warte auf vollständiges Laden ("Erneute Veröffentlichungen" Reiter)
            # Dieser Reiter erscheint erst, wenn die Seite komplett geladen ist
            await page.wait_for_timeout(3000)

            # Zusätzlich warte auf network idle für API-Calls
            try:
                await page.wait_for_load_state("networkidle", timeout=5000)
            except Exception:
                # Ignorieren - Seite sollte trotzdem genug geladen sein
                pass

            # Nochmal warten für Live-Status-Prüfung durch TikTok
            await page.wait_for_timeout(2000)

            # Screenshot für Debugging (optional, nur wenn DEBUG=1)
            if os.environ.get("DEBUG") == "1":
                await page.screenshot(path=f"/tmp/tiktok-{username}.png")

            # Account-scoped LIVE indicators only. Sidebar/recommendation labels
            # are outside the exact /@username/live link and never count.
            # Method 1: live icon inside the exact account link
            live_link = page.locator(", ".join(live_href_selectors(username))).first
            has_live_link = await is_visible(live_link)
            live_icon_visible = (
                has_live_link
                and await is_visible(
                    live_link.locator(
                        '[data-e2e="live-icon"], [class*="LiveBadge"], '
                        '[class*="live-indicator"]'
                    ).first
                )
            )

            # Method 2: exact LIVE text/badge inside the account link
            live_badge = (
                live_link.locator("text=/^LIVE$/i").first
                if has_live_link
                else page.locator("body > __never_match__")
            )
            live_badge_visible = await is_visible(live_badge)

            # Method 3: Live-Rahmen am Profilkopf/Avatar
            profile_selectors = [
                '[data-e2e="user-page"] img[data-e2e="avatar"]',
                '[data-e2e="user-page"] div[data-e2e="profile-avatar"] img',
                'main header img[data-e2e="avatar"]',
                'main header [class*="avatar"] img',
            ]

            has_live_border = False
            for selector in profile_selectors:
                profile_img = await page.query_selector(selector)
                if profile_img:
                    styles = await profile_img.evaluate(
                        """el => {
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
                        }"""
                    )

                    # Prüfe auf rote/live-farbige Rahmen
                    red_indicators = [
                        styles["borderColor"],
                        styles["outlineColor"],
                        styles["parentBorderColor"],
                    ]

                    for color in red_indicators:
                        if color and any(
                            indicator in color
                            for indicator in ("255", "red", "rgb(254", "fe2c55", "#fe2c")
                        ):
                            has_live_border = True
                            break

                    # Box-Shadow für Live-Indikator (TikTok nutzt oft Glow-Effekte)
                    box_shadow = styles["boxShadow"]
                    if box_shadow and ("255" in box_shadow or "254" in box_shadow):
                        has_live_border = True

                    if has_live_border:
                        break

            # Method 4: exact account LIVE link
            # Method 5: live indicator inside that account link
            live_indicator_visible = (
                has_live_link
                and await is_visible(
                    live_link.locator(
                        '[class*="live-indicator"], div[class*="LiveBadge"]'
                    ).first
                )
            )

            is_live = (
                has_live_link
                or has_live_border
                or live_icon_visible
                or live_indicator_visible
                or live_badge_visible
            )

            emit_json(
                {
                    "username": username,
                    "isLive": is_live,
                    "timestamp": timestamp(),
                    "indicators": {
                        "liveIcon": live_icon_visible,
                        "liveBadge": live_badge_visible,
                        "liveBorder": has_live_border,
                        "liveLink": has_live_link,
                        "liveIndicator": live_indicator_visible,
                    },
                }
            )

            return is_live

        except Exception as error:
            emit_json(
                {
                    "error": True,
                    "status": "technical_error",
                    "message": str(error),
                    "stack": "".join(
                        traceback.format_exception(type(error), error, error.__traceback__)
                    ),
                    "timestamp": timestamp(),
                },
                file=sys.stderr,
            )
            return None
        finally:
            await browser.close()


def main():
    try:
        username = normalize_username(sys.argv[1] if len(sys.argv) > 1 else None)
    except Exception as error:
        print("Usage: node tiktok-check-profile.js <username>", file=sys.stderr)
        print(str(error), file=sys.stderr)
        raise SystemExit(64)

    enforce_load_limit("playwright_basic")

    result = asyncio.run(check_live_status(username))
    raise SystemExit(2 if result is None else (0 if result else 1))


if __name__ == "__main__":
    main()
