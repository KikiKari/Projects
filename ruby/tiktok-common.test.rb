#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "8574e0a6edf3bf520639d06cbab38238dcceaa49bcd3b4704a353ef91336fa42", "source_sha256": "a53191c31c8f3e0c2cf2f32b08da78e3ddf05a87beb8d40862645641631e7855", "target_language": "ruby"}
# tiktok-common.test.js — portiert nach ruby
# Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live/scripts/tiktok-common.test.js
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

require 'assert'
require 'playwright'

require_relative 'tiktok-common'

def main
  assert_equal(normalize_username('@example_creator'), 'example_creator')
  assert_equal(normalize_username(' example_creator '), 'example_creator')
  assert_raises { normalize_username('example_creator;id') }
  assert_equal(live_href_selectors('example_creator'), [
    'a[href="/@example_creator/live"]',
    'a[href^="/@example_creator/live?"]'
  ])
  assert_equal(load_state({
    'TIKTOK_TEST_LOAD_PER_CPU' => '2',
    'TIKTOK_MAX_LOAD_PER_CPU' => '1.5'
  }).overloaded, true)
  assert_equal(
    is_allowed_stream_url?('https://pull-flv-f77-tt04.tiktokcdn-eu.com/game/live.flv?sign=x'),
    true
  )
  assert_equal(
    is_allowed_stream_url?('https://attacker.example/path/tiktokcdn/video.flv'),
    false
  )
  assert_equal(
    is_allowed_stream_url?('http://pull-flv-f77-tt04.tiktokcdn-eu.com/game/live.flv'),
    false
  )
  allowed_url = 'https://pull-flv-f77-tt04.tiktokcdn-eu.com/game/live.flv?sign=x'
  assert_equal(is_successful_stream_response?(200, allowed_url), true)
  assert_equal(is_successful_stream_response?(206, allowed_url), true)
  assert_equal(is_successful_stream_response?(404, allowed_url), false)
  assert_equal(
    normalize_extractor_result(
      { success: false, status: 'offline' },
      'streamlink',
      'example_creator'
    ).status,
    'technical_error'
  )
  assert_equal(
    normalize_extractor_result(
      { success: true, status: 'live' },
      'streamlink',
      'example_creator'
    ).status,
    'technical_error'
  )
  offline_result = normalize_extractor_result(
    { success: false, status: 'offline', url: allowed_url },
    'streamlink',
    'example_creator'
  )
  assert_equal(offline_result.status, 'offline')
  assert_equal(offline_result.url, nil)
  assert_equal(
    normalize_extractor_result(
      { success: true, status: 'live', url: allowed_url },
      'streamlink',
      'example_creator'
    ).status,
    'live'
  )
  assert_equal(
    classify_final_failure([
      { status: 'offline' },
      { status: 'dependency_missing' }
    ]),
    'offline'
  )
  assert_equal(exit_code_for_result({ success: false, status: 'restricted' }), 1)
  assert_equal(
    exit_code_for_result({ success: false, status: 'technical_error' }),
    2
  )
  assert_equal(
    classify_direct_live_state({
      username: 'example_creator',
      current_path: '/@example_creator/live',
      title: 'Example (@example_creator) is LIVE - TikTok LIVE',
      body_text: 'Dieses LIVE enthält Themen, die unangenehm sein könnten.',
      successful_stream_response: false
    }).status,
    'restricted'
  )
  assert_equal(
    classify_direct_live_state({
      username: 'example_creator',
      current_path: '/@example_creator/live',
      title: 'Example (@example_creator) is LIVE - TikTok LIVE',
      body_text: 'LIVE has ended',
      successful_stream_response: false
    }).status,
    'offline'
  )
  assert_equal(
    classify_direct_live_state({
      username: 'example_creator',
      current_path: '/@example_creator/live',
      title: 'Example (@example_creator) is LIVE - TikTok LIVE',
      body_text: 'Suggested LIVE creators',
      successful_stream_response: true
    }).status,
    'live'
  )

  Playwright::Chromium.launch(headless: true) do |browser|
    page = browser.new_page
    page.set_content(<<~HTML)
      <aside><a href="/@other_creator/live"><span>LIVE</span></a></aside>
      <main><header><h1>example_creator</h1></header></main>
    HTML
    own_live_link = page.query_selector(live_href_selectors('example_creator').join(', '))
    assert_equal(own_live_link, nil, 'sidebar LIVE for another account must not match')
  end
end

def assert_equal(actual, expected, message = nil)
  unless actual == expected
    msg = message || "Expected #{expected.inspect}, got #{actual.inspect}"
    raise AssertionError.new(msg)
  end
end

def assert_raises
  begin
    yield
    raise AssertionError.new("Expected exception, but none was raised")
  rescue => e
    # Exception expected
  end
end

begin
  main
rescue => e
  warn e
  exit 1
end
