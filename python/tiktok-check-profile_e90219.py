#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "03f1336bc498bdb1c8a835e01994ed7e3851f90d82c558e964b99e24b1dc31a2", "source_sha256": "e90219318254f9b20057962724b153b7476a0511846415f2cc0a38bd9baa14f5", "target_language": "python"}
# tiktok-check-profile.js — portiert nach python
# Quelle: javascript, OpenClaw@gateway1:skills/tiktok-live/scripts/tiktok-check-profile.js
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

import json
import math
import os
import re
import sys
import traceback
from datetime import datetime, timezone

from playwright.sync_api import sync_playwright


def parse_number(value):
    if value is None:
        return None
    s = value.strip()
    if s == "":
        return 0.0
    try:
        lower = s.lower()
        if lower.startswith("0x"):
            return float(int(s, 16))
        if lower.startswith("0b"):
            return float(int(s, 2))
        if lower.startswith("0o"):
            return float(int(s, 8))
        return float(s)
    except ValueError:
        return None


def reject_busy_node():
    limit = parse_number(os.environ.get("TIKTOK_MAX_LOAD_PER_CPU"))
    if limit is None or not math.isfinite(limit) or limit <= 0:
        return

    cpu_count = max(1, os.cpu_count() or 1)
    try:
        load = os.getloadavg()[0]
    except (AttributeError, OSError):
        load = 0.0
    normalized_load = load / cpu_count
    if normalized_load > limit:
        print(
            f"NODE_BUSY normalizedLoad={normalized_load:.2f} limit={format(limit, 'g')}",
            file=sys.stderr,
        )
        sys.exit(75)


def timestamp():
    return datetime.now(timezone.utc).isoformat(timespec="milliseconds").replace(
        "+00:00", "Z"
    )


def check_live_status(username):
    with sync_playwright() as p:
        browser = p.chromium.launch(headless=True)
        context = browser.new_context(
            user_agent=(
                "Mozilla/5.0 (Windows NT 10.0; Win64; x64) "
                "AppleWebKit/537.36 (KHTML, like Gecko) "
                "Chrome/120.0.0.0 Safari/537.36"
            ),
            viewport={"width": 1920, "height": 1080},
        )
        page = context.new_page()

        try:
            page.goto(
                f"https://www.tiktok.com/@{username}",
                wait_until="domcontentloaded",
                timeout=30000,
            )

            page.wait_for_timeout(2000)

            verstanden_button = page.query_selector(
                'button:has-text("Verstanden"), '
                '[data-e2e="cookie-banner-accept"], '
                'button:has-text("Accept")'
            )
            if verstanden_button:
                try:
                    verstanden_button.click()
                except Exception:
                    pass
                page.wait_for_timeout(1000)

            cookie_selectors = [
                'button:has-text("Akzeptieren")',
                'button:has-text("Alle akzeptieren")',
                'button:has-text("Allow all")',
                'button:has-text("Accept all")',
                'button.TUXButton:has-text("Accept")',
                '[data-testid="cookie-policy-banner-accept"]',
            ]

            for selector in cookie_selectors:
                btn = page.query_selector(selector)
                if btn:
                    try:
                        btn.click()
                    except Exception:
                        pass
                    page.wait_for_timeout(500)
                    break

            page.wait_for_timeout(3000)

            try:
                page.wait_for_load_state("networkidle", timeout=5000)
            except Exception:
                pass

            page.wait_for_timeout(2000)

            if os.environ.get("DEBUG") == "1":
                page.screenshot(path=f"/tmp/tiktok-{username}.png")

            profile_scope = page.locator(
                '[data-e2e="creator-page-header"], [data-e2e="profile-avatar"]'
            )
            live_icon = profile_scope.locator('[data-e2e="live-icon"]').first
            try:
                live_icon_visible = live_icon.is_visible()
            except Exception:
                live_icon_visible = False

            live_badge_visible = False
            profile_badge = profile_scope.get_by_text(
                re.compile(r"^LIVE$", re.IGNORECASE)
            ).first
            try:
                live_badge_visible = profile_badge.is_visible()
            except Exception:
                live_badge_visible = False

            profile_selectors = [
                'img[data-e2e="avatar"]',
                'div[data-e2e="profile-avatar"] img',
                '[data-e2e="creator-page-header"] img[alt*="profile"]',
            ]

            has_live_border = False
            for selector in profile_selectors:
                profile_img = page.query_selector(selector)
                if profile_img:
                    styles = profile_img.evaluate(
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

                    red_indicators = [
                        styles.get("borderColor"),
                        styles.get("outlineColor"),
                        styles.get("parentBorderColor"),
                    ]

                    for color in red_indicators:
                        if color and (
                            "255" in color
                            or "red" in color
                            or "rgb(254" in color
                            or "fe2c55" in color
                            or "#fe2c" in color
                        ):
                            has_live_border = True
                            break

                    box_shadow = styles.get("boxShadow")
                    if box_shadow and ("255" in box_shadow or "254" in box_shadow):
                        has_live_border = True

                    if has_live_border:
                        break

            live_link = page.query_selector(f'a[href*="/@{username}/live"]')
            has_live_link = live_link is not None

            live_indicator = profile_scope.locator(
                '[class*="live-indicator"], div[class*="LiveBadge"]'
            ).first
            try:
                live_indicator_visible = live_indicator.is_visible()
            except Exception:
                live_indicator_visible = False

            is_live = (
                live_icon_visible
                or live_badge_visible
                or has_live_border
                or has_live_link
                or live_indicator_visible
            )

            print(
                json.dumps(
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
                    },
                    indent=2,
                    ensure_ascii=False,
                )
            )

            browser.close()
            return is_live

        except Exception as error:
            try:
                browser.close()
            except Exception:
                pass
            print(
                json.dumps(
                    {
                        "error": True,
                        "message": str(error),
                        "stack": traceback.format_exc(),
                        "timestamp": timestamp(),
                    },
                    ensure_ascii=False,
                ),
                file=sys.stderr,
            )
            sys.exit(1)


def main():
    raw_username = sys.argv[1] if len(sys.argv) > 1 else None
    if not raw_username:
        print("Usage: node tiktok-check-profile.js <username>", file=sys.stderr)
        sys.exit(1)

    username = re.sub(r"^@+", "", raw_username)
    if not username:
        print("Username must not be empty", file=sys.stderr)
        sys.exit(1)

    reject_busy_node()

    try:
        is_live = check_live_status(username)
        sys.exit(0 if is_live else 1)
    except Exception as error:
        print(
            json.dumps(
                {
                    "error": True,
                    "message": str(error),
                    "timestamp": timestamp(),
                },
                ensure_ascii=False,
            ),
            file=sys.stderr,
        )
        sys.exit(1)


if __name__ == "__main__":
    main()
