#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "ded3445a39963c660b1ec9304791c7f5cc5954278a5fc94217782ab672199617", "source_sha256": "a53191c31c8f3e0c2cf2f32b08da78e3ddf05a87beb8d40862645641631e7855", "target_language": "python"}
# tiktok-common.test.js — portiert nach python
# Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live/scripts/tiktok-common.test.js
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

import sys
from playwright.sync_api import sync_playwright

from tiktok_common import (
    classify_direct_live_state,
    classify_final_failure,
    exit_code_for_result,
    is_allowed_stream_url,
    is_successful_stream_response,
    live_href_selectors,
    load_state,
    normalize_extractor_result,
    normalize_username,
)


def main():
    assert normalize_username('@example_creator') == 'example_creator'
    assert normalize_username(' example_creator ') == 'example_creator'
    try:
        normalize_username('example_creator;id')
    except Exception:
        pass
    else:
        raise AssertionError('normalize_username should raise for invalid username')

    assert live_href_selectors('example_creator') == [
        'a[href="/@example_creator/live"]',
        'a[href^="/@example_creator/live?"]'
    ]

    assert load_state({
        'TIKTOK_TEST_LOAD_PER_CPU': '2',
        'TIKTOK_MAX_LOAD_PER_CPU': '1.5'
    }).overloaded is True

    assert is_allowed_stream_url('https://pull-flv-f77-tt04.tiktokcdn-eu.com/game/live.flv?sign=x') is True
    assert is_allowed_stream_url('https://attacker.example/path/tiktokcdn/video.flv') is False
    assert is_allowed_stream_url('http://pull-flv-f77-tt04.tiktokcdn-eu.com/game/live.flv') is False

    allowed_url = 'https://pull-flv-f77-tt04.tiktokcdn-eu.com/game/live.flv?sign=x'
    assert is_successful_stream_response(200, allowed_url) is True
    assert is_successful_stream_response(206, allowed_url) is True
    assert is_successful_stream_response(404, allowed_url) is False

    assert normalize_extractor_result(
        {'success': 'false', 'status': 'offline'},
        'streamlink',
        'example_creator'
    ).status == 'technical_error'

    assert normalize_extractor_result(
        {'success': True, 'status': 'live'},
        'streamlink',
        'example_creator'
    ).status == 'technical_error'

    offline_result = normalize_extractor_result(
        {'success': False, 'status': 'offline', 'url': allowed_url},
        'streamlink',
        'example_creator'
    )
    assert offline_result.status == 'offline'
    assert offline_result.url is None

    assert normalize_extractor_result(
        {'success': True, 'status': 'live', 'url': allowed_url},
        'streamlink',
        'example_creator'
    ).status == 'live'

    assert classify_final_failure([
        {'status': 'offline'},
        {'status': 'dependency_missing'}
    ]) == 'offline'

    assert exit_code_for_result({'success': False, 'status': 'restricted'}) == 1
    assert exit_code_for_result({'success': False, 'status': 'technical_error'}) == 2

    assert classify_direct_live_state({
        'username': 'example_creator',
        'current_path': '/@example_creator/live',
        'title': 'Example (@example_creator) is LIVE - TikTok LIVE',
        'body_text': 'Dieses LIVE enthält Themen, die unangenehm sein könnten.',
        'successful_stream_response': False
    }).status == 'restricted'

    assert classify_direct_live_state({
        'username': 'example_creator',
        'current_path': '/@example_creator/live',
        'title': 'Example (@example_creator) is LIVE - TikTok LIVE',
        'body_text': 'LIVE has ended',
        'successful_stream_response': False
    }).status == 'offline'

    assert classify_direct_live_state({
        'username': 'example_creator',
        'current_path': '/@example_creator/live',
        'title': 'Example (@example_creator) is LIVE - TikTok LIVE',
        'body_text': 'Suggested LIVE creators',
        'successful_stream_response': True
    }).status == 'live'

    with sync_playwright() as p:
        browser = p.chromium.launch(headless=True)
        try:
            page = browser.new_page()
            page.set_content("""
                <aside><a href="/@other_creator/live"><span>LIVE</span></a></aside>
                <main><header><h1>example_creator</h1></header></main>
            """)
            own_live_link = page.query_selector(', '.join(live_href_selectors('example_creator')))
            assert own_live_link is None, 'sidebar LIVE for another account must not match'
        finally:
            browser.close()


if __name__ == '__main__':
    try:
        main()
    except Exception as error:
        print(error, file=sys.stderr)
        sys.exit(1)
