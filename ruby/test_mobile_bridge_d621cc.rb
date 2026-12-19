#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "b92d920caaa9d41d838fa06e18ee6ff8073d7c6b05cbbb0b905223fc67b4bfc2", "source_sha256": "d621cc235822749be89b878ff4aa2281b7b365bec6ae097309a7992a2c988600", "target_language": "ruby"}
# test_mobile_bridge.cjs — portiert nach ruby
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_mobile_bridge.cjs
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

def assert_ok(condition, message = "Assertion failed")
  raise message unless condition
end

def assert_strict_equal(actual, expected, message)
  raise message unless actual == expected
end

def env_or_default(name, default)
  value = ENV[name]
  value && !value.empty? ? value : default
end

root = File.expand_path("..", __dir__)
bridge_path = File.join(root, "mobile-shared", "webview-bridge.js")
source = File.read(bridge_path, encoding: "UTF-8")

system("node", "--check", bridge_path) or raise "SyntaxError: #{bridge_path}"

assert_ok(source.include?('location.hostname !== "www.tiktok.com"'))
assert_ok(source.include?("root.top === root"))
assert_ok(source.include?("if (!isTop) return"))
assert_ok(source.include?("MAX_MESSAGE_BYTES = 64 * 1024"))
assert_ok(source.include?("MAX_AUDIO_SECONDS = 12"))
assert_ok(source.include?("QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400"))
assert_ok(source.include?("ALLOWED_COMMANDS"))
assert_ok(source.include?('"set-auto-reconnect"'))
assert_ok(source.include?('"set-limiter"'))
assert_ok(source.include?('"scan-recommendations"'))
assert_ok(source.include?('"cancel-recommendation-scan"'))
assert_ok(source.include?("MAX_MEDIA_URLS = 12"))
assert_ok(source.include?("const mediaUrls = new Map()"))
assert_ok(source.include?('emit("media-url"'))
assert_ok(source.include?('addEventListener("message"'))
assert_ok(!source.include?(".send ="))
assert_ok(!source.include?("document.cookie"))
assert_ok(!source.include?("localStorage"))
assert_ok(source.include?('FORCE_RETURN_KEY = "tlc-force-return"'))
assert_ok(source.include?("sessionStorage.getItem(FORCE_RETURN_KEY)"))
assert_ok(!source.include?("sessionStorage.clear"))
assert_ok(!source.include?("innerHTML"))

default_root = File.join(root, "..")
ios_root = env_or_default("TLC_IOS_ROOT", default_root)
android_root = env_or_default("TLC_ANDROID_ROOT", default_root)

[
  File.join(ios_root, "mobile", "ios", "Resources", "webview-bridge.js"),
  File.join(android_root, "mobile", "android", "app", "src", "main", "res", "raw", "webview_bridge.js")
].each do |copy|
  assert_strict_equal(File.read(copy, encoding: "UTF-8"), source, "Bridge copy drifted: #{copy}")
end

puts "PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards"
