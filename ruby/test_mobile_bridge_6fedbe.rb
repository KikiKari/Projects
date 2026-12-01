#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "baf89a462ae86154339d8c1f1193b4c3afb067afa5e4ca15f86db170db1d4746", "source_sha256": "6fedbe9fcdd0c383b535033e5e8a47eb3a6b6d0853c53fa4762561031e4b2aa4", "target_language": "ruby"}
# test_mobile_bridge.cjs — portiert nach ruby
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_mobile_bridge.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

require 'pathname'
require 'fileutils'

def assert(condition, message = "Assertion failed")
  raise message unless condition
end

def assert_equal(actual, expected, message = nil)
  raise message || "Expected #{expected}, but got #{actual}" unless actual == expected
end

def assert_includes(haystack, needle, message = nil)
  raise message || "Expected to find '#{needle}' in string" unless haystack.include?(needle)
end

def assert_not_includes(haystack, needle, message = nil)
  raise message || "Did not expect to find '#{needle}' in string" if haystack.include?(needle)
end

# Get the directory of this script
script_dir = Pathname.new(__FILE__).dirname
root = script_dir.parent.to_s

bridge_path = File.join(root, "mobile-shared", "webview-bridge.js")

# Read the source file
source = File.read(bridge_path, encoding: 'UTF-8')

# In Ruby we don't have vm.Script, but we can at least verify the file exists and is readable
raise "Could not read #{bridge_path}" unless File.exist?(bridge_path)

# Perform assertions on content
assert_includes(source, 'location.hostname !== "www.tiktok.com"')
assert_includes(source, "root.top === root")
assert_includes(source, "if (!isTop) return")
assert_includes(source, "MAX_MESSAGE_BYTES = 64 * 1024")
assert_includes(source, "MAX_AUDIO_SECONDS = 12")
assert_includes(source, "QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400")
assert_includes(source, "ALLOWED_COMMANDS")
assert_includes(source, '"set-auto-reconnect"')
assert_includes(source, '"set-limiter"')
assert_includes(source, '"scan-recommendations"')
assert_includes(source, '"cancel-recommendation-scan"')
assert_includes(source, "MAX_MEDIA_URLS = 12")
assert_includes(source, "const mediaUrls = new Map()")
assert_includes(source, 'emit("media-url"')
assert_includes(source, "addEventListener(\"message\"")
assert_not_includes(source, ".send =")
assert_not_includes(source, "document.cookie")
assert_not_includes(source, "localStorage")
assert_includes(source, 'FORCE_RETURN_KEY = "tlc-force-return"')
assert_includes(source, "sessionStorage.getItem(FORCE_RETURN_KEY)")
assert_not_includes(source, "sessionStorage.clear")
assert_not_includes(source, "innerHTML")

# Check copies
copies = [
  File.join(root, "..", "mobile", "ios", "Resources", "webview-bridge.js"),
  File.join(root, "..", "mobile", "android", "app", "src", "main", "res", "raw", "webview_bridge.js")
]

copies.each do |copy|
  assert_equal(File.read(copy, encoding: 'UTF-8'), source, "Bridge copy drifted: #{copy}")
end

puts "PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards"
