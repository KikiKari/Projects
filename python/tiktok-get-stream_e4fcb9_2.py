#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "2bc41604961696339e5b48d27495ca975c11b80226da07ac72908fa2bb340b9f", "source_sha256": "e4fcb95b6aa05b8fa419b7ed085317debab4e29b8cfb62a4d3ab8ec952610874", "target_language": "python"}
# tiktok-get-stream.js — portiert nach python
# Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/tiktok-get-stream.js
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

"""
Enhanced TikTok LIVE URL extractor.

Order: Playwright response interception, streamlink, then yt-dlp. Every
result is schema-normalized and must be an allowed HTTPS TikTok-CDN FLV
URL. Fallbacks use fixed argument arrays, bounded output, timeouts, and
process-group cleanup.

Exit 0 = URL, 1 = offline/restricted/no URL, 2 = dependency/technical
failure, 75 = overloaded before Playwright startup.
"""

import asyncio
import json
import os
import re
import signal
import subprocess
import sys
import time
import random
from pathlib import Path
from typing import Any, Dict, List, Optional, Tuple

# Import common functions from tiktok-common module
try:
    from tiktok_common import (
        classify_final_failure,
        enforce_load_limit,
        exit_code_for_result,
        forced_offline,
        is_successful_stream_response,
        normalize_extractor_result,
        normalize_username,
        quality_key_from_url
    )
except ImportError:
    # Fallback for when tiktok-common is in the same directory
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    from tiktok_common import (
        classify_final_failure,
        enforce_load_limit,
        exit_code_for_result,
        forced_offline,
        is_successful_stream_response,
        normalize_extractor_result,
        normalize_username,
        quality_key_from_url
    )

FALLBACK_TIMEOUT_MS = 45000
FALLBACK_MAX_OUTPUT = 1024 * 1024


def log(message: str) -> None:
    """Log message to stderr."""
    print(message, file=sys.stderr)


def run_fallback(script_path: str, args: List[str]) -> Dict[str, Any]:
    """Run fallback script with bounded output and timeout."""
    stdout = []
    stderr = []
    overflow = False

    def collect(target: List[str], chunk: bytes) -> None:
        nonlocal overflow
        next_text = ''.join(target) + chunk.decode('utf-8', errors='replace')
        if len(next_text.encode('utf-8')) > FALLBACK_MAX_OUTPUT:
            overflow = True
            return
        target.clear()
        target.append(next_text)

    try:
        # Start process group
        process = subprocess.Popen(
            ['bash', script_path] + args,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            start_new_session=True,
            stdin=subprocess.DEVNULL
        )

        # Set up timeout
        start_time = time.time()
        timed_out = False

        while True:
            # Check timeout
            elapsed = time.time() - start_time
            if elapsed * 1000 > FALLBACK_TIMEOUT_MS:
                timed_out = True
                try:
                    os.killpg(os.getpgid(process.pid), signal.SIGTERM)
                except ProcessLookupError:
                    pass
                time.sleep(3)
                try:
                    os.killpg(os.getpgid(process.pid), signal.SIGKILL)
                except ProcessLookupError:
                    pass
                break

            # Read output
            if process.stdout:
                chunk = process.stdout.read(1024)
                if chunk:
                    collect(stdout, chunk)
            if process.stderr:
                chunk = process.stderr.read(1024)
                if chunk:
                    collect(stderr, chunk)

            # Check if process is done
            retcode = process.poll()
            if retcode is not None:
                break

            # Small sleep to avoid busy waiting
            time.sleep(0.1)

        # Handle overflow
        if overflow:
            return {
                'code': 2,
                'stdout': '',
                'stderr': 'fallback output exceeded limit'
            }

        # Handle timeout
        if timed_out:
            return {
                'code': 2,
                'stdout': ''.join(stdout).strip(),
                'stderr': f"{''.join(stderr).strip()}\nfallback timeout"
            }

        # Normal exit
        return {
            'code': process.returncode if process.returncode is not None else 2,
            'stdout': ''.join(stdout).strip(),
            'stderr': ''.join(stderr).strip()
        }

    except Exception as e:
        return {
            'code': 2,
            'stdout': ''.join(stdout).strip(),
            'stderr': f"{''.join(stderr).strip()}\n{str(e)}"
        }


def parse_fallback_result(method: str, username: str, execution: Dict[str, Any]) -> Dict[str, Any]:
    """Parse fallback execution result."""
    for text in [execution['stdout'], execution['stderr']]:
        if not text:
            continue
        try:
            value = json.loads(text)
            if isinstance(value, dict) and value:
                return normalize_extractor_result(value, method, username)
        except json.JSONDecodeError:
            continue
    return normalize_extractor_result({
        'success': False,
        'status': 'overloaded' if execution['code'] == 75 else 'technical_error',
        'method': method,
        'username': username,
        'message': execution['stderr'] or f"fallback exited {execution['code']}"
    }, method, username)


def playwright_preflight() -> Dict[str, Any]:
    """Check if Playwright Chromium is available."""
    try:
        from playwright.sync_api import sync_playwright
        with sync_playwright() as p:
            executable = p.chromium.executable_path
            if os.access(executable, os.X_OK):
                return {'ok': True, 'executable': executable}
            else:
                return {
                    'ok': False,
                    'status': 'dependency_missing',
                    'error': f"Playwright Chromium not executable: {executable}"
                }
    except ImportError:
        return {
            'ok': False,
            'status': 'dependency_missing',
            'error': 'Playwright not installed'
        }
    except Exception as e:
        return {
            'ok': False,
            'status': 'dependency_missing',
            'error': f"Playwright Chromium unavailable: {str(e)}"
        }


def human_delay(min_ms: int = 2000, max_ms: int = 4000) -> int:
    """Generate random delay in milliseconds."""
    return random.randint(min_ms, max_ms)


async def handle_popups(page) -> bool:
    """Handle DSGVO and login popups."""
    closed = False

    # DSGVO
    dsgvo_selectors = [
        'button:has-text("Verstanden")',
        '[data-e2e="cookie-banner-accept"]',
        'button:has-text("Accept")',
        'button:has-text("Akzeptieren")',
        'button:has-text("Alle akzeptieren")',
        'button:has-text("Allow all")',
        'button:has-text("Accept all")',
        '[data-testid="cookie-policy-banner-accept"]'
    ]
    for sel in dsgvo_selectors:
        try:
            btn = await page.wait_for_selector(sel, state='visible', timeout=3000)
            if btn:
                await btn.click()
                await asyncio.sleep(human_delay(1000, 2000) / 1000)
                closed = True
                break
        except Exception:
            continue

    # Login Pop-up 1: "Bei TikTok anmelden" → X-Button
    try:
        login_text = await page.query_selector('text="Bei TikTok anmelden"')
        if login_text:
            close_btn = await page.query_selector(
                'div[role="dialog"] [aria-label="Close"], '
                'div[role="dialog"] button[aria-label="Schließen"], '
                'div[role="dialog"] svg'
            )
            if close_btn:
                await close_btn.click()
                await asyncio.sleep(human_delay(1000, 2000) / 1000)
                closed = True
    except Exception:
        pass

    # Login Pop-up 2: "Jetzt nicht" Button
    try:
        skip_btn = await page.query_selector(
            'button:has-text("Jetzt nicht"), button:has-text("Not now")'
        )
        if skip_btn:
            await skip_btn.click()
            await asyncio.sleep(human_delay(1000, 2000) / 1000)
            closed = True
    except Exception:
        pass

    return closed


async def check_restrictions(page) -> Dict[str, Any]:
    """Check if stream is restricted."""
    restriction_texts = [
        'text="Bei TikTok anmelden"',
        'text=/Dieses LIVE enthält Themen/',
        'text="Melde dich an für das vollständige Erlebnis"',
        'text=/Melde dich an für das volle/',
        'text="Log in to TikTok"',
        'text=/mature content/',
        'text=/age-restricted/'
    ]
    for sel in restriction_texts:
        try:
            # Handle regex patterns
            if sel.startswith('text=/') and sel.endswith('/'):
                pattern = sel[6:-1]
                # Try to find element with text matching pattern
                elements = await page.query_selector_all('text=')
                for el in elements:
                    text = await el.inner_text()
                    if re.search(pattern, text, re.IGNORECASE):
                        return {
                            'restricted': True,
                            'reason': pattern.replace('/', '')
                        }
            else:
                # Simple text selector
                el = await page.query_selector(sel)
                if el and await el.is_visible():
                    return {
                        'restricted': True,
                        'reason': sel.replace('text=', '').replace('"', '')
                    }
        except Exception:
            continue
    return {'restricted': False, 'reason': None}


async def extract_with_playwright(username: str, quality_preference: str) -> Dict[str, Any]:
    """Extract stream URL using Playwright."""
    preflight = playwright_preflight()
    if not preflight['ok']:
        return {
            'success': False,
            'method': 'playwright',
            'status': preflight['status'],
            'error': preflight['error']
        }

    browser = None
    try:
        from playwright.async_api import async_playwright

        async with async_playwright() as p:
            browser = await p.chromium.launch(
                headless=True,
                args=[
                    '--no-sandbox',
                    '--disable-setuid-sandbox',
                    '--disable-gpu',
                    '--disable-dev-shm-usage'
                ]
            )
            context = await browser.new_context(
                user_agent=(
                    'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
                    '(KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36'
                ),
                viewport={'width': 1920, 'height': 1080}
            )
            page = await context.new_page()

            # Collect FLV URLs via event listener
            collected_urls = []

            async def handle_response(response):
                url = response.url
                if (
                    len(collected_urls) < 100 and
                    is_successful_stream_response(response.status, url)
                ):
                    collected_urls.append({
                        'url': url,
                        'status': response.status,
                        'timestamp': asyncio.get_event_loop().time()
                    })

            page.on('response', handle_response)

            # Navigate to /live
            await page.goto(
                f'https://www.tiktok.com/@{username}/live',
                wait_until='domcontentloaded',
                timeout=30000
            )

            # Handle popups
            await handle_popups(page)

            # Wait for page to build
            await asyncio.sleep(human_delay(3000, 5000) / 1000)
            try:
                await page.wait_for_load_state('networkidle', timeout=10000)
            except Exception:
                pass

            # Check restrictions
            restrictions = await check_restrictions(page)
            if restrictions['restricted']:
                log(f"Playwright: Stream restricted - {restrictions['reason']}")
                return {
                    'success': False,
                    'method': 'playwright',
                    'status': 'restricted',
                    'restricted': True,
                    'reason': restrictions['reason']
                }

            # Try to play video if needed
            try:
                video = await page.query_selector('video')
                if video:
                    await video.evaluate('v => v.play()')
            except Exception:
                pass

            # Wait for FLV URLs
            await asyncio.sleep(human_delay(8000, 12000) / 1000)

            # Second popup attempt
            await handle_popups(page)
            await asyncio.sleep(human_delay(3000, 5000) / 1000)

            # Re-check restrictions
            restrictions2 = await check_restrictions(page)
            if restrictions2['restricted']:
                log(f"Playwright: Stream became restricted after wait - {restrictions2['reason']}")
                return {
                    'success': False,
                    'method': 'playwright',
                    'status': 'restricted',
                    'restricted': True,
                    'reason': restrictions2['reason']
                }

            # Evaluate collected URLs
            if not collected_urls:
                log('Playwright: No FLV URLs captured via network monitoring.')
                return {
                    'success': False,
                    'method': 'playwright',
                    'status': 'offline',
                    'restricted': False,
                    'reason': 'No FLV URLs found'
                }

            # Deduplicate and sort by quality
            unique_urls = list(
                {item['url'].split('?')[0]: item for item in collected_urls}.values()
            )

            # Apply quality preference
            quality_order = {
                'original': [
                    '_origin.flv', '_uhd_60.flv', '_hd_60.flv', '_hd.flv',
                    '_sd.flv', '_ld.flv'
                ],
                '1080p60': [
                    '_uhd_60.flv', '_hd_60.flv', '_hd.flv', '_sd.flv', '_ld.flv'
                ],
                '720p60': ['_hd_60.flv', '_hd.flv', '_sd.flv', '_ld.flv'],
                '720p': ['_hd.flv', '_sd.flv', '_ld.flv'],
                '540p': ['_sd.flv', '_ld.flv'],
                '360p': ['_ld.flv'],
                'auto': [
                    '_origin.flv', '_uhd_60.flv', '_hd_60.flv', '_hd.flv',
                    '_sd.flv', '_ld.flv'
                ]
            }.get(quality_preference, [])

            best_url = None
            for suffix in quality_order:
                for url_item in unique_urls:
                    if suffix in url_item['url']:
                        best_url = url_item
                        break
                if best_url:
                    break

            if not best_url and quality_preference in ['auto', 'original']:
                best_url = unique_urls[0]

            if not best_url:
                return {
                    'success': False,
                    'method': 'playwright',
                    'status': 'quality_unavailable',
                    'reason': f"Requested quality {quality_preference} was not captured in this fresh browser session"
                }

            return {
                'success': True,
                'status': 'live',
                'method': 'playwright',
                'username': username,
                'url': best_url['url'],
                'quality': quality_preference,
                'allUrls': [
                    {
                        'url': item['url'],
                        'quality': quality_key_from_url(item['url'])
                    }
                    for item in unique_urls
                ],
                'allUrlsCount': len(unique_urls),
                'timestamp': asyncio.get_event_loop().time()
            }

    except Exception as error:
        log(f"Playwright error: {str(error)}")
        return {
            'success': False,
            'method': 'playwright',
            'status': 'technical_error',
            'error': str(error)
        }
    finally:
        if browser:
            try:
                await browser.close()
            except Exception:
                pass


async def try_streamlink(username: str, quality: str) -> Dict[str, Any]:
    """Try streamlink fallback."""
    script_path = os.path.join(
        os.path.dirname(os.path.abspath(__file__)),
        'extraction-methods',
        'extract-tiktok-streamlink.sh'
    )
    execution = run_fallback(script_path, [username, quality, '--json'])
    return parse_fallback_result('streamlink', username, execution)


async def try_yt_dlp(username: str, quality: str) -> Dict[str, Any]:
    """Try yt-dlp fallback."""
    script_path = os.path.join(
        os.path.dirname(os.path.abspath(__file__)),
        'extraction-methods',
        'extract-tiktok-yt-dlp.sh'
    )
    yt_format = {
        'original': 'hls-origin/hls-pull/hls-uhd_60/hls-hd_60/hls-hd/hls-sd/hls-ld/flv-origin/flv-hd/flv-ld',
        '1080p60': 'hls-uhd_60/hls-hd_60/hls-hd/hls-sd/hls-ld/flv-hd/flv-ld',
        '720p60': 'hls-hd_60/hls-hd/hls-sd/hls-ld/flv-hd/flv-ld',
        '720p': 'hls-hd/hls-sd/hls-ld/flv-hd/flv-sd/flv-ld',
        '540p': 'hls-sd/hls-ld/flv-sd/flv-ld',
        '360p': 'hls-ld/flv-ld',
        'auto': 'hls-origin/hls-hd/hls-sd/hls-ld/hls-pull/flv-origin/flv-hd/flv-ld'
    }.get(quality, 'hls-origin/hls-hd/hls-sd/hls-ld/hls-pull/flv-origin/flv-hd/flv-ld')

    execution = run_fallback(script_path, [username, yt_format, '--json'])
    return parse_fallback_result('yt-dlp', username, execution)


async def get_stream_url(username: str, quality_preference: str = 'auto') -> Dict[str, Any]:
    """Main function with fallback chain."""
    timestamp = asyncio.get_event_loop().time()

    # --- 1. Playwright ---
    log(f"[1/3] Trying Playwright for @{username}...")
    pw_result = await extract_with_playwright(username, quality_preference)
    if pw_result['success']:
        pw_result['timestamp'] = timestamp
        return pw_result
    if pw_result['status'] in ['restricted', 'overloaded']:
        return pw_result
    log(f"Playwright result: {pw_result.get('reason') or pw_result.get('error') or 'failed'}")

    # --- 2. Streamlink ---
    log(f"[2/3] Trying streamlink for @{username} (quality: {quality_preference})...")
    sl_result = await try_streamlink(username, quality_preference)
    if sl_result['success']:
        return sl_result
    if sl_result['status'] in ['restricted', 'overloaded']:
        return sl_result
    log(f"Streamlink result: {sl_result.get('message') or sl_result.get('error') or 'failed'}")

    # --- 3. yt-dlp ---
    log(f"[3/3] Trying yt-dlp for @{username}...")
    yt_result = await try_yt_dlp(username, quality_preference)
    if yt_result['success']:
        return yt_result
    if yt_result['status'] in ['restricted', 'overloaded']:
        return yt_result
    log(f"yt-dlp result: {yt_result.get('message') or yt_result.get('error') or 'failed'}")

    # --- All failed ---
    status = classify_final_failure([pw_result, sl_result, yt_result])
    return {
        'success': False,
        'status': status,
        'username': username,
        'message': 'All extraction methods failed (Playwright, streamlink, yt-dlp).',
        'playwrightReason': pw_result.get('reason') or pw_result.get('error'),
        'streamlinkReason': sl_result.get('message') or sl_result.get('error'),
        'ytdlpReason': yt_result.get('message') or yt_result.get('error'),
        'timestamp': timestamp
    }


def main():
    """CLI entry point."""
    if len(sys.argv) < 3:
        print(
            'Usage: python3 tiktok-get-stream.py <username> '
            '[quality: original|1080p60|720p60|720p|540p|360p|auto] [--json]',
            file=sys.stderr
        )
        sys.exit(1)

    try:
        cli_username = normalize_username(sys.argv[2])
    except ValueError as e:
        print(str(e), file=sys.stderr)
        sys.exit(64)

    enforce_load_limit('playwright_streamlink_ytdlp')
    if forced_offline('playwright_streamlink_ytdlp', cli_username):
        sys.exit(1)

    # Parse arguments
    args = sys.argv[3:]
    cli_quality = 'auto'
    cli_json = False

    for arg in args:
        if arg.startswith('--'):
            if arg == '--json':
                cli_json = True
        else:
            cli_quality = arg

    if cli_quality not in [
        'original', '1080p60', '720p60', '720p', '540p', '360p', 'auto'
    ]:
        print(
            'Invalid quality; expected original, 1080p60, 720p60, 720p, 540p, 360p, or auto',
            file=sys.stderr
        )
        sys.exit(64)

    # Run async main
    result = asyncio.run(get_stream_url(cli_username, cli_quality))

    if cli_json:
        print(json.dumps(result, indent=2))
    else:
        if result['success']:
            print(result['url'])
        else:
            print(result.get('message', 'Unknown error'), file=sys.stderr)

    sys.exit(exit_code_for_result(result))


if __name__ == '__main__':
    main()
