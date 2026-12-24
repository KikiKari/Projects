#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "02dd6e0ca66d4bb0514f64d51344087d419c24c780e65060eddcbb74c6f68021", "source_sha256": "1c74aa0ec785639584af8f4d4e128e120c85d9712a7fca7650c80bfc0c1fe946", "target_language": "python"}
# tiktok-get-stream.js — portiert nach python
# Quelle: javascript, OpenClaw@gateway1:skills/tiktok-live/scripts/tiktok-get-stream.js
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

"""
TikTok Stream URL Extractor
Führt zuerst den profilgebundenen Status-Checker aus.
Nur bei bestätigtem Live-Status werden FLV-Netzwerk-URLs erfasst.
Offline wird keine Stream-URL ausgegeben.
"""

import asyncio
import json
import math
import os
import re
import shutil
import subprocess
import sys
from datetime import datetime, timezone
from pathlib import Path

from playwright.async_api import async_playwright


def timestamp():
    return datetime.now(timezone.utc).isoformat(timespec="milliseconds").replace("+00:00", "Z")


def reject_busy_node():
    try:
        limit = float(os.environ.get("TIKTOK_MAX_LOAD_PER_CPU", ""))
    except ValueError:
        limit = math.nan

    if not math.isfinite(limit) or limit <= 0:
        return

    cpu_count = max(1, os.cpu_count() or 1)
    try:
        normalized_load = os.getloadavg()[0] / cpu_count
    except (AttributeError, OSError):
        return

    if normalized_load > limit:
        print(
            f"NODE_BUSY normalizedLoad={normalized_load:.2f} limit={limit}",
            file=sys.stderr,
        )
        raise SystemExit(75)


def parse_live_status(output):
    try:
        result = json.loads(output)
        return result.get("isLive") is True
    except (json.JSONDecodeError, AttributeError, TypeError):
        return False


def verify_live_status(username):
    checker_path = Path(__file__).resolve().parent / "tiktok-check-profile.js"
    node_executable = shutil.which("node") or "node"

    try:
        completed = subprocess.run(
            [node_executable, str(checker_path), username],
            env=os.environ.copy(),
            capture_output=True,
            text=True,
            timeout=60,
            check=True,
        )
        return parse_live_status(completed.stdout)
    except (subprocess.CalledProcessError, subprocess.TimeoutExpired, OSError) as error:
        output = getattr(error, "stdout", None) or getattr(error, "stderr", None)
        if output:
            return parse_live_status(output)
        return False


def quality(url):
    suffix_ranks = [
        ("_origin.", 600),
        ("_uhd_60.", 550),
        ("_uhd.", 540),
        ("_hd_60.", 500),
        ("_hd.", 450),
        ("_sd.", 350),
        ("_ld.", 250),
    ]
    for suffix, rank in suffix_ranks:
        if suffix in url:
            return rank

    match = re.search(r"(\d+)p", url)
    return int(match.group(1)) if match else 0


async def get_stream_url(username):
    if not verify_live_status(username):
        print(
            json.dumps(
                {
                    "username": username,
                    "isLive": False,
                    "error": "User is not currently live.",
                    "timestamp": timestamp(),
                },
                separators=(",", ":"),
                ensure_ascii=False,
            ),
            file=sys.stderr,
        )
        return False

    async with async_playwright() as playwright:
        browser = await playwright.chromium.launch(headless=True)
        context = await browser.new_context(
            user_agent=(
                "Mozilla/5.0 (Windows NT 10.0; Win64; x64) "
                "AppleWebKit/537.36 (KHTML, like Gecko) "
                "Chrome/120.0.0.0 Safari/537.36"
            )
        )
        page = await context.new_page()

        flv_urls = []

        # Monitor network traffic for FLV streams
        def on_request(request):
            url = request.url
            if ".flv" in url or "pull-flv" in url:
                flv_urls.append(
                    {
                        "url": url,
                        "type": request.resource_type,
                        "timestamp": timestamp(),
                    }
                )

        page.on("request", on_request)

        try:
            # Navigate to live page
            await page.goto(
                f"https://www.tiktok.com/@{username}/live",
                wait_until="load",
                timeout=60000,
            )

            # Wait for potential DSGVO/consent dialogs
            await page.wait_for_timeout(3000)

            # Accept cookies if present
            accept_button = await page.query_selector(
                'button[data-e2e="cookie-banner-accept"]'
            )
            if accept_button:
                await accept_button.click()
                await page.wait_for_timeout(1000)

            # Wait for stream to load (5-10 seconds typically)
            await page.wait_for_timeout(8000)
            # Additional wait to allow network requests for FLV URLs to be captured
            await page.wait_for_timeout(10000)

            # Try to trigger video play if needed
            video = await page.query_selector("video")
            if video:
                try:
                    await video.evaluate("(v) => v.play()")
                except Exception:
                    pass
                await page.wait_for_timeout(3000)

            await browser.close()

            if flv_urls:
                # Deduplicate URLs
                unique_by_url = {}
                for item in flv_urls:
                    unique_by_url[item["url"]] = item
                unique_urls = list(unique_by_url.values())

                # Sort by quality indicator (if present in URL)
                unique_urls.sort(key=lambda item: quality(item["url"]), reverse=True)

                print(
                    json.dumps(
                        {
                            "username": username,
                            "isLive": True,
                            "streamCount": len(unique_urls),
                            "streams": unique_urls,
                            "vlcCommand": f'vlc "{unique_urls[0]["url"]}"',
                            "timestamp": timestamp(),
                        },
                        indent=2,
                        ensure_ascii=False,
                    )
                )
                return True

            print(
                json.dumps(
                    {
                        "username": username,
                        "isLive": False,
                        "error": "No stream URLs found - user may not be live",
                        "timestamp": timestamp(),
                    },
                    separators=(",", ":"),
                    ensure_ascii=False,
                ),
                file=sys.stderr,
            )
            return False

        except Exception as error:
            await browser.close()
            print(
                json.dumps(
                    {
                        "error": True,
                        "message": str(error),
                        "timestamp": timestamp(),
                    },
                    separators=(",", ":"),
                    ensure_ascii=False,
                ),
                file=sys.stderr,
            )
            return False


async def main():
    if len(sys.argv) < 2 or not sys.argv[1]:
        print("Usage: node tiktok-get-stream.js <username>", file=sys.stderr)
        return 1

    username = sys.argv[1].lstrip("@")
    if not username:
        print("Username must not be empty", file=sys.stderr)
        return 1

    reject_busy_node()

    try:
        success = await get_stream_url(username)
        return 0 if success else 1
    except Exception as error:
        print(
            json.dumps(
                {
                    "error": True,
                    "message": str(error),
                    "timestamp": timestamp(),
                },
                separators=(",", ":"),
                ensure_ascii=False,
            ),
            file=sys.stderr,
        )
        return 1


if __name__ == "__main__":
    sys.exit(asyncio.run(main()))
