#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "2c080a62177913475eb034b1ced39deb9790d999f88c7029f544b07aa2573cc5", "source_sha256": "936c6e8c471f328a11317781bf628366871738b72e1e4ece900691507231dd15", "target_language": "python"}
# tiktok-get-stream.js — portiert nach python
# Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live/scripts/tiktok-get-stream.js
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

"""
Basic TikTok LIVE URL extractor.

Accepts only observed HTTPS TikTok-CDN .flv responses with HTTP 2xx.
Success writes one naked URL to stdout. Offline/no URL exits 1, dependency
or technical failure exits 2, and preflight overload exits 75.
"""

import sys
import json
import os
import re
from datetime import datetime
from playwright.sync_api import sync_playwright, TimeoutError as PlaywrightTimeoutError

from tiktok_common import (
    enforce_load_limit,
    forced_offline,
    is_successful_stream_response,
    normalize_username,
    quality_key_from_url
)


def main():
    if len(sys.argv) < 3:
        print("Usage: python tiktok-get-stream.py <username> [--json]", file=sys.stderr)
        sys.exit(64)

    try:
        username = normalize_username(sys.argv[2])
    except Exception as error:
        print(f"Usage: python tiktok-get-stream.py <username> [--json]", file=sys.stderr)
        print(str(error), file=sys.stderr)
        sys.exit(64)

    enforce_load_limit('playwright_network_basic')
    json_output = '--json' in sys.argv
    if forced_offline('playwright_network_basic', username):
        sys.exit(1)

    try:
        with sync_playwright() as p:
            browser = p.chromium.launch(headless=True)
            context = browser.new_context(
                user_agent='Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36'
            )
            page = context.new_page()

            flv_urls = []
            max_collected_urls = 100

            def handle_response(response):
                url = response.url
                if (
                    len(flv_urls) < max_collected_urls and
                    is_successful_stream_response(response.status, url)
                ):
                    flv_urls.append({
                        'url': url,
                        'status': response.status,
                        'timestamp': datetime.utcnow().isoformat() + 'Z'
                    })

            page.on('response', handle_response)

            try:
                # Navigate to live page
                page.goto(f'https://www.tiktok.com/@{username}/live', wait_until='load', timeout=60000)

                # Wait for potential DSGVO/consent dialogs
                page.wait_for_timeout(3000)

                # Accept cookies if present
                accept_button = page.query_selector('button[data-e2e="cookie-banner-accept"]')
                if accept_button:
                    accept_button.click()
                    page.wait_for_timeout(1000)

                # Wait for stream to load (5-10 seconds typically)
                page.wait_for_timeout(8000)

                # Try to trigger video play if needed
                video = page.query_selector('video')
                if video:
                    try:
                        video.evaluate('v => v.play()')
                    except Exception:
                        pass
                    page.wait_for_timeout(3000)

                if flv_urls:
                    # Deduplicate URLs
                    unique_urls = list({item['url']: item for item in flv_urls}.values())

                    # Sort by quality indicator (if present in URL)
                    def get_quality(url):
                        match = re.search(r'(\d+)p', url)
                        return int(match.group(1)) if match else 0

                    unique_urls.sort(key=lambda x: get_quality(x['url']), reverse=True)

                    result = {
                        'success': True,
                        'status': 'live',
                        'method': 'playwright',
                        'username': username,
                        'isLive': True,
                        'streamCount': len(unique_urls),
                        # Keep the full signed URL: TikTok stream URLs are unusable
                        # without their query string.
                        'streams': [
                            {
                                **item,
                                'quality': quality_key_from_url(item['url'])
                            }
                            for item in unique_urls[:10]
                        ],
                        'url': unique_urls[0]['url'],
                        'timestamp': datetime.utcnow().isoformat() + 'Z'
                    }
                    print(json.dumps(result) if json_output else unique_urls[0]['url'])
                    sys.exit(0)
                else:
                    error_result = {
                        'success': False,
                        'status': 'offline',
                        'method': 'playwright',
                        'username': username,
                        'isLive': False,
                        'error': 'No stream URLs found - user may not be live',
                        'timestamp': datetime.utcnow().isoformat() + 'Z'
                    }
                    print(json.dumps(error_result), file=sys.stderr)
                    sys.exit(1)

            except Exception as error:
                error_result = {
                    'error': True,
                    'status': 'technical_error',
                    'method': 'playwright',
                    'message': str(error),
                    'timestamp': datetime.utcnow().isoformat() + 'Z'
                }
                print(json.dumps(error_result), file=sys.stderr)
                sys.exit(2)
            finally:
                browser.close()

    except Exception as error:
        error_result = {
            'error': True,
            'status': 'dependency_missing',
            'method': 'playwright',
            'message': f'Playwright Chromium unavailable: {str(error)}',
            'timestamp': datetime.utcnow().isoformat() + 'Z'
        }
        print(json.dumps(error_result), file=sys.stderr)
        sys.exit(2)


if __name__ == '__main__':
    main()
