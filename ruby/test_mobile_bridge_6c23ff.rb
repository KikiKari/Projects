#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "eccf3f890a0e8bab3403ace39cbe697c8e106b6a5e61213a832cb79df8ac38bc", "source_sha256": "6c23ff00768ce1330418c830e49267b41cc1b3cf0c85a0af4b35a0130c6bcc4f", "target_language": "ruby"}
# test_mobile_bridge.cjs — portiert nach ruby
# Quelle: javascript, Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_mobile_bridge.cjs
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

require "open3"

def assert(condition, message = "Assertion failed")
  raise message unless condition
end

def assert_equal(expected, actual, message = nil)
  return if expected == actual
  raise message || "Expected #{expected.inspect} to equal #{actual.inspect}"
end

root = File.expand_path("..", __dir__)
bridge_path = File.join(root, "mobile-shared", "webview-bridge.js")
source = File.read(bridge_path, encoding: "UTF-8")

_stdout, stderr, status = Open3.capture3("node", "--check", bridge_path)
raise "Syntax error in #{bridge_path}: #{stderr}" unless status.success?

assert(source.include?('location.hostname !== "www.tiktok.com"'))
assert(source.include?("root.top === root"))
assert(source.include?("if (!isTop) return"))
assert(source.include?("MAX_MESSAGE_BYTES = 64 * 1024"))
assert(source.include?("MAX_AUDIO_SECONDS = 12"))
assert(source.include?("QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400"))
assert(source.include?("ALLOWED_COMMANDS"))
assert(source.include?('"set-auto-reconnect"'))
assert(source.include?('"set-limiter"'))
assert(source.include?('"scan-recommendations"'))
assert(source.include?('"cancel-recommendation-scan"'))
assert(source.include?("MAX_MEDIA_URLS = 12"))
assert(source.include?("const mediaUrls = new Map()"))
assert(source.include?('emit("media-url"'))
assert(source.include?('addEventListener("message"'))
assert(!source.include?(".send ="))
assert(!source.include?("document.cookie"))
assert(!source.include?("localStorage"))
assert(source.include?('FORCE_RETURN_KEY = "tlc-force-return"'))
assert(source.include?("sessionStorage.getItem(FORCE_RETURN_KEY)"))
assert(!source.include?("sessionStorage.clear"))
assert(!source.include?("innerHTML"))

copies = [File.join(root, "..", "mobile", "ios", "Resources", "webview-bridge.js")]
env_root = ENV["TLC_ANDROID_ROOT"]
if env_root && !env_root.empty?
  copies << File.join(env_root, "mobile", "android", "app", "src", "main", "res", "raw", "webview_bridge.js")
end

copies.each do |copy|
  assert_equal(source, File.read(copy, encoding: "UTF-8"), "Bridge copy drifted: #{copy}")
end

puts "PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards"
