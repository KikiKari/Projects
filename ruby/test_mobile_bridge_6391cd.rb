#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "8172e0475a84f2570fa7a824f5a8f80c929646a5a8a59f37628b02da34b9b696", "source_sha256": "6391cdc2962b097d9208e2eef66b237304295896cafd28cf842ae9aba661ce2f", "target_language": "ruby"}
# test_mobile_bridge.cjs — portiert nach ruby
# Quelle: javascript, Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_mobile_bridge.cjs
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

require "open3"

def assert(condition, message = "Assertion failed")
  raise message unless condition
end

root = File.expand_path("..", __dir__)
bridge_path = File.join(root, "mobile-shared", "webview-bridge.js")
source = File.read(bridge_path, encoding: "UTF-8")

begin
  _stdout, stderr, status = Open3.capture3("node", "--check", bridge_path)
  unless status.success?
    raise "JavaScript syntax error in #{bridge_path}:\n#{stderr}"
  end
rescue Errno::ENOENT
  raise "Node.js is required to validate JavaScript syntax"
end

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

copies = []
ios_root = ENV["TLC_IOS_ROOT"]
if ios_root && !ios_root.empty?
  copies << File.join(ios_root, "mobile", "ios", "Resources", "webview-bridge.js")
end
copies << File.join(root, "..", "mobile", "android", "app", "src", "main", "res", "raw", "webview_bridge.js")

copies.each do |copy|
  copy_source = File.read(copy, encoding: "UTF-8")
  assert(copy_source == source, "Bridge copy drifted: #{copy}")
end

puts "PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards"
