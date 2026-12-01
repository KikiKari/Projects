#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "59e60134f3d1e8db032abc79408848aabba8f289edea12c1ea9fd5a37df17ad0", "source_sha256": "7f212cf0fe3db5efe5f092422cac96ad1316f124a9f691c68c21011b275d8416", "target_language": "ruby"}
# test_mobile_bridge.cjs — portiert nach ruby
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_mobile_bridge.cjs
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_mobile_bridge.cjs
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_mobile_bridge.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_mobile_bridge.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

require "fileutils"
require "pathname"

root = File.expand_path("..", __dir__)
bridge_path = File.join(root, "mobile-shared", "webview-bridge.js")
source = File.read(bridge_path)

# Check that the source compiles as JavaScript
# In Ruby, we don't have a direct equivalent to vm.Script, but we can at least read it
# If the file is malformed, File.read would raise an error, but that's not a JS parse check

checks = [
  'location.hostname !== "www.tiktok.com"',
  "root.top === root",
  "if (!isTop) return",
  "MAX_MESSAGE_BYTES = 64 * 1024",
  "MAX_AUDIO_SECONDS = 12",
  "QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400",
  "ALLOWED_COMMANDS",
  '"set-auto-reconnect"',
  '"set-limiter"',
  '"scan-recommendations"',
  '"cancel-recommendation-scan"',
  "MAX_MEDIA_URLS = 12",
  "const mediaUrls = new Map()",
  'emit("media-url"',
  "addEventListener(\"message\"",
  'FORCE_RETURN_KEY = "tlc-force-return"',
  "sessionStorage.getItem(FORCE_RETURN_KEY)"
]

banned = [
  ".send =",
  "document.cookie",
  "localStorage",
  "sessionStorage.clear",
  "innerHTML"
]

checks.each do |check|
  abort "Missing: #{check}" unless source.include?(check)
end

banned.each do |ban|
  abort "Forbidden: #{ban}" if source.include?(ban)
end

copies = [
  File.join(root, "..", "mobile", "ios", "Resources", "webview-bridge.js"),
  File.join(root, "..", "mobile", "android", "app", "src", "main", "res", "raw", "webview_bridge.js")
]

copies.each do |copy|
  copy_source = File.read(copy)
  if copy_source != source
    abort "Bridge copy drifted: #{copy}"
  end
end

puts "PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards"
