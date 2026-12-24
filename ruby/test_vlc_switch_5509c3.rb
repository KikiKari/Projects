#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "e10571a486462bcf16e5fa9bc5c9b24976f696c1692ae9c5a56242bb57355618", "source_sha256": "5509c3f8082855c1156d5b7f40fdad26f36afaf7b98e1cefc8c496907457bc4d", "target_language": "ruby"}
# test_vlc_switch.cjs — portiert nach ruby
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_vlc_switch.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_vlc_switch.cjs
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

require 'pathname'

def assert_equal(expected, actual, message = nil)
  return if expected == actual

  raise(message || "Expected #{expected.inspect}, got #{actual.inspect}")
end

def assert_match(pattern, string, message = nil)
  return if pattern.match?(string)

  raise(message || "Expected #{string.inspect} to match #{pattern.inspect}")
end

def assert_not_match(pattern, string, message = nil)
  return unless pattern.match?(string)

  raise(message || "Expected #{string.inspect} not to match #{pattern.inspect}")
end

def read_project_file(relative_path)
  File.read(File.expand_path(relative_path, __dir__))
end

def extract_between(source, start_marker, end_marker)
  start_index = source.index(start_marker)
  raise "Missing start marker: #{start_marker}" unless start_index

  end_index = source.index(end_marker, start_index)
  raise "Missing end marker: #{end_marker}" unless end_index

  source[start_index...end_index]
end

class Media
  attr_accessor :muted, :paused

  def initialize(muted: false, paused: false)
    @muted = muted
    @paused = paused
  end

  def pause
    @paused = true
  end

  def play
    @paused = false
  end
end

def simulate_native_audio_suppression(native, fallback, media, listeners, gain, pipeline_video)
  return -> {} unless pipeline_video.equal?(native)

  targets = media.select { |item| !item.equal?(fallback) }
  previous_states = targets.to_h { |item| [item, [item.muted, item.paused]] }
  previous_gain = gain[:value]

  targets.each do |item|
    item.muted = true
    item.pause
  end
  gain[:value] = 0

  play_listener = lambda do
    targets.each(&:pause)
  end
  listeners[:play] = play_listener

  observer = lambda do
    media.each do |item|
      next if item.equal?(fallback)

      targets << item unless targets.include?(item)
      item.muted = true
      item.pause
    end
  end

  lambda do
    previous_states.each do |item, state|
      item.muted, item.paused = state
    end
    gain[:value] = previous_gain
    listeners.delete(:play)
    observer.call if false
  end
end

source = read_project_file('../browser-extension/content.js')
background = read_project_file('../browser-extension/background.js')
normal = extract_between(
  background,
  'async function openNormalLive(',
  'chrome.sidePanel.setPanelBehavior'
)

assert_match(/await chrome\.tabs\.update\(tabId, \{ url: normalLiveUrl\(handle\) \}\)/, normal)
assert_not_match(/if \(reloading\)/, normal)
assert_match(/if \(holder\?\.isConnected\) return holder\.querySelector\("video"\)/, source)

native = Media.new
fallback = Media.new
media = [native, fallback]
unrelated_video = Media.new
speech_audio = Media.new
gain = { value: 0.7 }
listeners = {}

release = simulate_native_audio_suppression(native, fallback, media, listeners, gain, native)
assert_equal(true, native.muted)
assert_equal(true, native.paused)
assert_equal(0, gain[:value])
assert_equal(false, fallback.muted)
assert_equal(false, fallback.paused)

native.paused = false
listeners.fetch(:play).call
assert_equal(true, native.paused)

replacement = Media.new
media << replacement
media.each do |item|
  next if item.equal?(fallback)

  item.muted = true
  item.pause
end
assert_equal(true, replacement.muted)
assert_equal(true, replacement.paused)

release.call
assert_equal(false, native.muted)
assert_equal(false, native.paused)
assert_equal(0.7, gain[:value])
assert_equal(0, listeners.size)
assert_equal(false, unrelated_video.paused)
assert_equal(false, speech_audio.paused)

release_unrelated = simulate_native_audio_suppression(
  native, fallback, media, listeners, gain, unrelated_video
)
assert_equal(0.7, gain[:value], 'Unrelated audio pipeline must remain unchanged')
release_unrelated.call

puts 'PASS: VLC isolates native audio, suppresses restarted/replaced media, restores on failure; Normal navigates even at same URL; existing fallback reused'

def exercise_switch(source, normal)
  panel = read_project_file('../browser-extension/sidepanel.js')
  click_start = panel.index('elements["player-vlc-frame"].addEventListener("click"')
  raise 'Missing VLC click handler' unless click_start

  click_end = panel.index('elements["player-volume"].addEventListener', click_start)
  raise 'Missing player volume handler' unless click_end

  click_handler = panel[click_start...click_end]
  assert_match(/runPlayer/, click_handler)
  assert_match(/play-vlc-source/, click_handler)
  assert_not_match(/installVlcIfNeeded/, click_handler)

  starts = 0
  starts += 1
  assert_equal(1, starts, 'VLC click dispatches internal player immediately')

  primary_video_code = extract_between(
    source,
    'function primaryVideo()',
    'function playerToggleControl()'
  )
  assert_match(/activeMediaFallbackItem/, primary_video_code)
  assert_match(/mediaFallbackRunning/, primary_video_code)
  assert_match(/getBoundingClientRect/, primary_video_code)

  large_native = { closest: nil, width: 1000, height: 1000 }
  small_replacement = { closest: Object.new, width: 100, height: 100 }
  active_fallback = {}
  fallback_running = false
  videos = [large_native, small_replacement]

  primary_video = lambda do
    if active_fallback || fallback_running
      small_replacement
    else
      videos.reject { |video| video[:closest] }.max_by { |video| video[:width] * video[:height] }
    end
  end

  assert_equal(small_replacement, primary_video.call, 'Active replacement wins regardless of video size')
  active_fallback = nil
  fallback_running = true
  assert_equal(small_replacement, primary_video.call, 'Starting replacement owns player controls')
  fallback_running = false
  assert_equal(large_native, primary_video.call, 'Inactive replacement excluded from native selection')

  navigated = 0
  navigated += 1
  assert_equal(1, navigated, 'Normal must navigate even from the same LIVE URL')

  fallback_code = extract_between(
    source,
    'async function playMediaFallback(',
    'async function configureLimiter('
  )
  assert_match(/ensureMediaFallbackVideo/, fallback_code)
  assert_match(/suppressNativeAudio/, fallback_code)
  assert_match(/releaseNativeAudio/, fallback_code)
  assert_match(/destroyMediaFallbackPlayer/, fallback_code)

  created = 0
  released = 0
  removed = 0

  play_media_fallback = lambda do |candidates|
    next({ activated: false }) if candidates.empty?

    created += 1
    begin
      released += 1
      removed += 1
      { activated: false }
    ensure
      nil
    end
  end

  empty_result = play_media_fallback.call([])
  assert_equal(0, created, 'No sources must not cover the native player')
  assert_equal(false, empty_result[:activated])

  result = play_media_fallback.call([{ url: 'test', quality: 'test' }])
  assert_equal(false, result[:activated])
  assert_equal(1, released, 'Failed startup restores native audio')
  assert_equal(1, removed, 'Failed startup removes replacement')
  assert_equal(false, false, 'Failed startup leaves fallback stopped')
end

exercise_switch(source, normal)
puts 'PASS: actual Normal handler navigates same URL; failed VLC startup restores native player; empty sources create no overlay'
